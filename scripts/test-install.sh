#!/usr/bin/env bash
# test-install.sh — сквозной прогон install.sh в песочнице bubblewrap (bwrap).
#
# Что проверяется (на копии репозитория и подменённом HOME, без root):
#   - первый прогон: симлинки конфигов, fish-файлы, заглушка model.sh, шрифт,
#     settings-menu; ветка не-systemd (systemd скрыт); пропуск NVIDIA-фикса
#     (Nvidia-драйвер скрыт); автоматический обходной путь для старого waybar
#     (в песочнице waybar-шим 버전 0.14.1); вызов fisher update; проверка
#     sway -C в конце;
#   - config.legacy: валидный JSON, drawer-группы развёрнуты в модули;
#   - второй прогон: идемпотентность (без дублей в config.local и бэкапов);
#   - третий прогон: сбой fisher (удаляет fish_plugins, как настоящий при
#     офлайне) — install.sh должен восстановить fish_plugins из репозитория.
#
# Все root-действия (sudo/pacman/systemctl/paru/yay/flatpak) — шимы: только
# пишут в лог и выходят с кодом 0. Fisher — отдельный случай: это функция
# fish (vendor_functions.d), а не бинарник в PATH, поэтому подменяется
# фейк-функцией ~/.config/fish/functions/fisher.fish (пользовательские
# функции fish перекрывают vendor-функции). Сеть в песочнице изолирована
# (--unshare-net), реальные пакеты не ставятся, система не меняется.
#
# Запуск (вручную, не в CI — нужен bwrap и разрешённые user namespaces):
#   ./scripts/test-install.sh
# Переменные окружения:
#   KEEP=1  не удалять песочницу после прогона (для отладки)
#
# Написано с помощью Claude Code (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M)
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"

if ! command -v bwrap >/dev/null 2>&1; then
    echo "bwrap (bubblewrap) не найден — тест пропускаю."
    exit 0
fi
if ! command -v git >/dev/null 2>&1; then
    echo "!! Нужен git (для копии репозитория)." >&2
    exit 1
fi

SCRATCH="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-install-test.XXXXXX")"
REPO_COPY="$SCRATCH/repo"
HOME_T="$SCRATCH/home"
SHIM="$SCRATCH/shim"
SHIM_LOG="$SCRATCH/shims.log"
LOG1="$SCRATCH/run1.log"
LOG2="$SCRATCH/run2.log"
LOG3="$SCRATCH/run3.log"
KEEP="${KEEP:-0}"

cleanup() {
    # Песочницу удаляем только при успехе и без KEEP=1 (иначе — для отладки).
    if [ "$FAIL" -eq 0 ] && [ "$KEEP" != "1" ]; then
        rm -rf "$SCRATCH"
    fi
}
FAIL=0
trap cleanup EXIT

echo "== Песочница: $SCRATCH"

# ------------------------------------------------- копия репозитория -----------
# Трекаемые + нетрекаемые (кроме игнорируемых) файлы — как в свежем clone.
mkdir -p "$REPO_COPY"
while IFS= read -r -d '' f; do
    mkdir -p "$REPO_COPY/$(dirname "$f")"
    cp -a "$REPO/$f" "$REPO_COPY/$f"
done < <(git -C "$REPO" ls-files --cached --others --exclude-standard -z)
# Машинно-локальные файлы (gitignored) на чистой системе отсутствуют:
rm -f "$REPO_COPY/.config/waybar/model.sh" \
      "$REPO_COPY/.config/sway/config.local" \
      "$REPO_COPY/.config/sway/no-idle.conf" \
      "$REPO_COPY/.config/sway/opencode-launch.sh"

# ------------------------------------------------------------- шимы ------------
mkdir -p "$HOME_T" "$SHIM" "$SCRATCH/runtime"
chmod 700 "$SCRATCH/runtime"   # wlroots требует точные права на XDG_RUNTIME_DIR
: > "$SHIM_LOG"

for s in sudo systemctl paru yay flatpak fisher pacman; do
    cat > "$SHIM/$s" <<EOF
#!/usr/bin/env bash
echo "[shim:$s] \$*" >> "$SHIM_LOG"
exit 0
EOF
    chmod +x "$SHIM/$s"
done

# waybar-шим: «старый» waybar — чтобы прогнать ветку обходного пути.
cat > "$SHIM/waybar" <<EOF
#!/usr/bin/env bash
echo "[shim:waybar] \$*" >> "$SHIM_LOG"
echo "Waybar v0.14.1"
EOF
chmod +x "$SHIM/waybar"

# Фейк-fisher: fisher — функция fish из vendor_functions.d, и функции fish
# имеют приоритет над PATH, поэтому shim-fisher недостижим. Пользовательская
# функция ~/.config/fish/functions/fisher.fish перекрывает vendor-функцию.
# Поведение: логирует вызов; если существует маркер $SCRATCH/fisher-fail —
# эмулирует сбой настоящего fisher (офлайн): удаляет fish_plugins и
# возвращает 1.
mkdir -p "$HOME_T/.config/fish/functions"
cat > "$HOME_T/.config/fish/functions/fisher.fish" <<EOF
function fisher --description 'fake fisher for install test'
    echo "[shim:fisher] \$argv" >> "$SHIM_LOG"
    if test -e "$SCRATCH/fisher-fail"
        command rm -f "\$HOME/.config/fish/fish_plugins"
        return 1
    end
    return 0
end
EOF

# ------------------------------------------------------------- запуски ---------
run_in_sandbox() {
    local logfile="$1"
    shift
    # Архивный usr-merge: симлинки /bin,/lib,/lib64,/sbin -> usr/* внутри
    # нового root bwrap (pivot_root в пустой tmpfs) не существуют, и
    # динамический загрузчик не находится (execvp: No such file or
    # directory). Воспроизводим их; на не-Arch системах с настоящими
    # каталогами — биндим их.
    #
    # /dev: внутри user namespace ядро форсирует nodev на монтированиях,
    # поэтому забинженный --bind'ом /dev/null неиспользуем (EACCES).
    # --dev-bind создаёт монтирование с доступом к устройствам; берём
    # минимальный набор узлов, а не весь /dev (в песочнице не будет,
    # например, NVIDIA-устройств хоста).
    local links=()
    local l
    for l in bin lib lib64 sbin; do
        if [ -L "/$l" ]; then
            links+=(--symlink "$(readlink "/$l")" "/$l")
        elif [ -d "/$l" ]; then
            links+=(--ro-bind "/$l" "/$l")
        fi
    done
    bwrap \
        --die-with-parent \
        --ro-bind /usr /usr \
        "${links[@]}" \
        --ro-bind /etc /etc \
        --bind /proc /proc \
        --tmpfs /proc/driver \
        --tmpfs /run \
        --tmpfs /tmp \
        --dir /dev \
        --dev-bind /dev/null /dev/null \
        --dev-bind /dev/urandom /dev/urandom \
        --dev-bind /dev/zero /dev/zero \
        --bind "$SCRATCH" "$SCRATCH" \
        --unshare-net \
        --chdir "$REPO_COPY" \
        env -i \
            HOME="$HOME_T" \
            XDG_RUNTIME_DIR="$SCRATCH/runtime" \
            LANG=C.UTF-8 \
            PATH="$SHIM:/usr/bin:/bin" \
            /usr/bin/bash "$REPO_COPY/install.sh" "$@" \
        > "$logfile" 2>&1
}

echo "== Прогон 1 (чистая установка) =="
RC1=0
run_in_sandbox "$LOG1" || RC1=$?
tail -n 5 "$LOG1" | sed 's/^/    /'

echo "== Прогон 2 (идемпотентность) =="
RC2=0
run_in_sandbox "$LOG2" || RC2=$?
tail -n 3 "$LOG2" | sed 's/^/    /'

echo "== Прогон 3 (сбой fisher: восстановление fish_plugins) =="
touch "$SCRATCH/fisher-fail"
RC3=0
run_in_sandbox "$LOG3" || RC3=$?
rm -f "$SCRATCH/fisher-fail"
tail -n 3 "$LOG3" | sed 's/^/    /'

# ------------------------------------------------------------- проверки --------
PASS=0
ok()  { echo "  ok:   $1"; PASS=$((PASS+1)); }
bad() { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }
check() { # check <описание> <команда...>
    local d="$1"; shift
    if "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d"; fi
}
check_file_eq() { # <описание> <файл1> <файл2>
    if cmp -s "$2" "$3"; then ok "$1"; else bad "$1"; fi
}
check_symlink_to() { # <описание> <симлинк> <цель>
    local actual
    actual="$(readlink "$2" 2>/dev/null || true)"
    if [ "$actual" = "$3" ]; then ok "$1"; else bad "$1 (получено: ${actual:-—})"; fi
}
check_log() { # <описание> <подстрока> <файл>
    if grep -qF "$2" "$3"; then ok "$1"; else bad "$1 (нет в логе: $2)"; fi
}
check_no_log() {
    if grep -qF "$2" "$3"; then bad "$1"; else ok "$1"; fi
}
# Строк с exec-запуском legacy-конфига в config.local (комментарии waybar-legacy.sh
# тоже упоминают config.legacy, поэтому считаем именно exec_always-строки).
count_legacy_exec() {
    grep -c '^exec_always.*config\.legacy' "$HOME_T/.config/sway/config.local" 2>/dev/null || true
}

echo "== Проверки прогона 1 =="
check "install.sh завершился с кодом 0" test "$RC1" -eq 0
for cfg in sway waybar mako wofi fuzzel fontconfig; do
    check_symlink_to "симлинк ~/.config/$cfg → репозиторий" \
        "$HOME_T/.config/$cfg" "$REPO_COPY/.config/$cfg"
done
check_file_eq "fish config.fish скопирован" \
    "$HOME_T/.config/fish/config.fish" "$REPO_COPY/.config/fish/config.fish"
check_file_eq "fish fish_plugins скопирован" \
    "$HOME_T/.config/fish/fish_plugins" "$REPO_COPY/.config/fish/fish_plugins"
check_file_eq "model.sh — заглушка (настоящего в копии нет)" \
    "$HOME_T/.config/waybar/model.sh" "$REPO_COPY/.config/waybar/model.sh.stub"
check_symlink_to "settings-menu в ~/.local/bin" \
    "$HOME_T/.local/bin/settings-menu" "$REPO_COPY/bin/settings-menu"
check_symlink_to "шрифт Selawik" \
    "$HOME_T/.local/share/fonts/selawik" "$REPO_COPY/fonts/selawik"
check_log "ветка не-systemd: сервисы пропущены с командами" "systemd не обнаружен" "$LOG1"
check_log "NVIDIA-фикс пропущен (драйвер скрыт)" "NVIDIA не обнаружена" "$LOG1"
check_log "обходной путь старого waybar запущен" "waybar-legacy.sh" "$LOG1"
check_log "fisher update вызван" "fisher: плагины установлены" "$LOG1"
check_log "финальная проверка sway -C выполнена" "Проверяю конфиг sway" "$LOG1"
check_no_log "sway -C прошёл без ошибок" "ругается на конфиг" "$LOG1"
check_log "шимы использовались (root-действия не тронули систему)" "shim:" "$SHIM_LOG"

echo "== Проверка config.legacy (обходной путь) =="
LEGACY="$HOME_T/.config/waybar/config.legacy"
check "config.legacy существует" test -f "$LEGACY"
check "config.legacy — валидный JSON" python3 -m json.tool "$LEGACY"
if python3 - "$LEGACY" <<'PY'
import json
import sys

bars = json.load(open(sys.argv[1], encoding="utf-8"))
top = next(b for b in bars if b.get("name") == "top")
bottom = next(b for b in bars if b.get("position") == "bottom")
need_top = {"custom/settings", "custom/shutdown", "custom/reboot", "custom/logout"}
assert need_top <= set(top["modules-right"]), f"top: {top['modules-right']}"
assert "tray" in bottom["modules-right"], f"bottom: {bottom['modules-right']}"
assert not any(k.startswith("group/") for b in bars for k in b), "остались group/-ключи"
PY
then
    ok "drawer-группы развёрнуты (power/tray модули на месте, group/ нет)"
else
    bad "drawer-группы развёрнуты"
fi
check "в config.local ровно одна перебивка запуска" \
    test "$(count_legacy_exec)" -eq 1

echo "== Проверки прогона 2 (идемпотентность) =="
check "install.sh завершился с кодом 0" test "$RC2" -eq 0
check "config.local не задублирован" \
    test "$(count_legacy_exec)" -eq 1
check "нет бэкапов *.bak-* в HOME" \
    test -z "$(find "$HOME_T" -name '*.bak-*' -print -quit)"

echo "== Проверки прогона 3 (сбой fisher) =="
check "install.sh завершился с кодом 0" test "$RC3" -eq 0
check_log "сбой fisher зафиксирован" "fisher update не удался" "$LOG3"
check_file_eq "fish_plugins восстановлен из репозитория" \
    "$HOME_T/.config/fish/fish_plugins" "$REPO_COPY/.config/fish/fish_plugins"
check "фейк-fisher вызывался во всех трёх прогонах" \
    test "$(grep -c 'shim:fisher' "$SHIM_LOG" 2>/dev/null || echo 0)" -ge 3

echo
echo "Результат: $PASS ok, $FAIL fail"
if [ "$FAIL" -gt 0 ]; then
    echo "Песочница сохранена для отладки: $SCRATCH (очистка: rm -rf '$SCRATCH')"
    exit 1
fi
echo "Все проверки пройдены."
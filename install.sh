#!/usr/bin/env bash
# install.sh — установка dotfiles-интерфейса на CachyOS/Arch
#
# Установщик дорабатывался с помощью Claude Code
# (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M)
#
#   git clone https://github.com/sqwuzze/sway-rice-dotfiles ~/dotfiles
#   cd ~/dotfiles && ./install.sh [--with-discord]
#
# Флаги:
#   --with-discord  также поставить Discord (по умолчанию не ставится)
#
# Идемпотентно: существующие конфиги бэкапятся, повторный запуск безопасен.
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"

WITH_DISCORD=0
for arg in "$@"; do
    case "$arg" in
        --with-discord) WITH_DISCORD=1 ;;
        *) echo "!! Неизвестный аргумент: $arg (доступен только --with-discord)" >&2; exit 1 ;;
    esac
done

# ---------------------------------------------------------------- пакеты ---

PKGS=(
    # Compositor + панель + уведомления + лаунчеры + терминал
    # (swaybg — фон «output * bg»; sway его сам не тянет)
    sway waybar mako wofi fuzzel foot swaybg
    # Буфер обмена, скриншоты, инструменты sway
    wl-clipboard cliphist grim slurp
    brightnessctl wlr-randr wdisplays
    # Блокировка экрана и сон (swayidle -> swaylock; обёртка .config/sway/idle.sh)
    swaylock swayidle
    # Звук: PipeWire (waybar «pulseaudio» работает через pipewire-pulse)
    pipewire pipewire-alsa pipewire-pulse wireplumber
    # Сеть/Bluetooth
    networkmanager network-manager-applet bluez
    # Порталы (расшаривание экрана, файлы) + XWayland (для Electron/старых X-приложений)
    xdg-desktop-portal xdg-desktop-portal-wlr xorg-xwayland
    # Python D-Bus/Gio — нужен waybar/media.sh
    python-gobject
    # Шрифты
    ttf-jetbrains-mono-nerd noto-fonts noto-fonts-cjk noto-fonts-emoji
    # fish: fisher — менеджер плагинов (ставит nvm.fish из fish_plugins);
    # fastfetch — логотип при открытии терминала (config.fish зовёт его безусловно)
    fisher fastfetch
    # Прочее
    nautilus btop pulsemixer git unzip zip
)

if ! command -v pacman >/dev/null 2>&1; then
    echo "!! pacman не найден — этот скрипт для Arch/CachyOS." >&2
    exit 1
fi

echo "==> Устанавливаю пакеты..."
sudo pacman -S --needed -- "${PKGS[@]}" || {
    echo "!! pacman вернул ошибку — возможно, какой-то пакет переименован"
    echo "  или недоступен. Список отсутствующих будет показан в конце."
}

# После установки проверяем каждый пакет и запоминаем недостающие —
# чтобы ошибки не потерялись в выводе pacman.
MISSING_PKGS=()
for p in "${PKGS[@]}"; do
    pacman -Q "$p" >/dev/null 2>&1 || MISSING_PKGS+=("$p")
done

# ---------------------------------------------------------------- конфиг ---

link_config() {
    local name="$1"
    local src="$REPO/.config/$name"
    local dst="$HOME/.config/$name"
    mkdir -p "$HOME/.config"
    if [ -e "$dst" ] && [ ! -L "$dst" ]; then
        local bak
        bak="${dst}.bak-$(date +%Y%m%d-%H%M%S)"
        echo "==> Бэкап $dst -> $bak"
        mv "$dst" "$bak"
    fi
    ln -sfn "$src" "$dst"
    echo "==> $dst -> $src"
}

for cfg in sway waybar mako wofi fuzzel fontconfig; do
    link_config "$cfg"
done

# ------------------------------------------- кнопка «▣» (model.sh) -----------
# Конфиг waybar и хоткей $mod+o вызывают ~/.config/waybar/model.sh — локальный
# скрипт с ключом API (в git не входит). Если его нет, ставим заглушку,
# чтобы модуль не падал: кнопка покажет «не настроен» и объяснится по клику.
if [ ! -e "$HOME/.config/waybar/model.sh" ]; then
    install -Dm755 "$REPO/.config/waybar/model.sh.stub" \
        "$HOME/.config/waybar/model.sh"
    echo "==> ~/.config/waybar/model.sh: заглушка (настоящий скрипт не найден)"
fi

# ------------------------------------------------------------------ fish ----
# fish-конфиг (зелёный промпт CachyOS + fastfetch) копируется пофайлово:
# в ~/.config/fish живут плагины fisher/nvm и история шелла, поэтому
# подменять весь каталог симлинком нельзя.
FISH_FILES=(config.fish colors.fish fish_plugins functions/fish_prompt.fish functions/unimatrix.fish)
for f in "${FISH_FILES[@]}"; do
    src="$REPO/.config/fish/$f"
    dst="$HOME/.config/fish/$f"
    mkdir -p "$(dirname "$dst")"
    if [ -e "$dst" ] && ! cmp -s "$src" "$dst"; then
        cp -a "$dst" "${dst}.bak-$(date +%Y%m%d-%H%M%S)"
    fi
    install -Dm644 "$src" "$dst"
done
echo "==> fish: промпт CachyOS + fastfetch установлены"

# fisher-плагины (nvm.fish из fish_plugins): fisher update идемпотентен,
# нужен интернет. Две тонкости:
#   1) fisher — это функция fish (vendor_functions.d), а не бинарник в PATH:
#      `command -v fisher` из bash даёт ложный отказ — спрашиваем сам fish;
#   2) при сбое fisher может УДАЛИТЬ fish_plugins (когда список плагинов
#      пуст — например, офлайн): восстанавливаем из копии в репозитории
#      (install.sh только что скопировал её сюда).
if fish -c 'type -q fisher' >/dev/null 2>&1; then
    if fish -c 'fisher update' >/dev/null 2>&1; then
        echo "==> fisher: плагины установлены (nvm.fish из fish_plugins)"
    else
        FP="$HOME/.config/fish/fish_plugins"
        if [ ! -s "$FP" ] && [ -f "$REPO/.config/fish/fish_plugins" ]; then
            install -Dm644 "$REPO/.config/fish/fish_plugins" "$FP"
        fi
        echo "!! fisher update не удался (нужен интернет?) — вручную: fish -c 'fisher update'"
    fi
else
    echo "!! fisher не найден — плагины fish (nvm.fish) не установлены."
    echo "   Поставь: sudo pacman -S fisher && fish -c 'fisher update'"
fi

# ------------------------------------------------- скрипты/утилиты в PATH ---

mkdir -p "$HOME/.local/bin"
ln -sfn "$REPO/bin/settings-menu" "$HOME/.local/bin/settings-menu"
echo "==> ~/.local/bin/settings-menu"

# ------------------------------------------------------------- шрифты ------

mkdir -p "$HOME/.local/share/fonts"
ln -sfn "$REPO/fonts/selawik" "$HOME/.local/share/fonts/selawik"
echo "==> Шрифт Selawik (замена Segoe UI) + fc-cache"
if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$HOME/.local/share/fonts" || true
fi

# ---------------------------------------------------------------- сервисы ---

echo "==> Включаю сервисы..."
if [ -d /run/systemd/system ]; then
    sudo systemctl enable NetworkManager 2>/dev/null || true
    sudo systemctl enable bluetooth     2>/dev/null || true
    # PipeWire — пользовательские юниты; на свежих Arch включены по умолчанию,
    # enable ничего не сломает.
    systemctl --user enable pipewire pipewire-pulse wireplumber 2>/dev/null || true
else
    # Не-systemd (Artix/runit, Void/openrc, Alpine/s6, dinit...): pacman есть,
    # systemctl нет — даём точные команды под конкретный init вместо ошибок.
    echo "==> systemd не обнаружен — включи сервисы вручную под свой init:"
    echo "    runit:  ln -s /etc/sv/NetworkManager /var/service/"
    echo "            ln -s /etc/sv/bluetoothd /var/service/"
    echo "    openrc: rc-update add NetworkManager default && rc-update add dbus default"
    echo "            rc-service NetworkManager start"
    echo "    dinit/s6 и другие — см. docs/install-other-distros.md"
fi

# --------------------------------------------- версия waybar (drawer'ы) ------
# Панели используют drawer-группы (power-drawer/tray-drawer) — они требуют
# waybar 0.15+. На старых версиях панель не запустится: автоматически
# разворачиваем группы в обычные списки модулей (scripts/waybar-legacy.sh)
# и перебиваем запуск упрощённым конфигом через ~/.config/sway/config.local.
if command -v waybar >/dev/null 2>&1; then
    WB_VER=$(waybar --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1 || true)
    if [ -n "$WB_VER" ]; then
        LOWEST=$(printf '%s\n0.15\n' "$WB_VER" | sort -V | head -1)
        if [ "$LOWEST" != "0.15" ]; then
            echo "!! waybar $WB_VER старше 0.15: drawer-группы панелей требуют 0.15+ —"
            echo "   запускаю обходной путь: scripts/waybar-legacy.sh"
            bash "$REPO/scripts/waybar-legacy.sh" || echo \
                "!! waybar-legacy.sh не удался — обходной путь вручную:" \
                "docs/install-other-distros.md («Что может не работать»)."
        fi
    fi
fi

# ------------------------------------------------------------- opencode v2 ---
# Кнопка «OpenCode» на верхней панели и хоткей $mod+o запускают opencode
# (через unsloth start opencode). В extra Arch opencode уже второй мажорной
# версии; ставим его, если он отсутствует или версия старее второй —
# идемпотентно, повторный запуск ничего не трогает.
OC_VER="$(opencode --version 2>/dev/null || true)"
OC_MAJOR="$(printf '%s\n' "$OC_VER" | grep -oE '[0-9]+' | head -1 || true)"
case "$OC_MAJOR" in
    ''|[01])  # не найден или старый — ставим второй мажора (pacman идемпотентен)
        echo "==> Ставлю opencode v2..."
        sudo pacman -S --needed -- opencode || echo \
            "!! pacman не поставил opencode. Альтернативы: официальный установщик" \
            "curl -fsSL https://opencode.ai/v2/install | bash или npm i -g @opencode/cli@latest"
        ;;
esac

# ------------------------------------------------------- Vesktop / Discord -----
# Кнопка ◈ на панели вызывает vesktop (nautilus уже в PKGS) — ставим Vesktop
# автоматически: paru/yay (vesktop-bin) или flatpak. Discord — только по
# флагу --with-discord (тяжёлый; в extra Arch он есть — сначала пробуем pacman).
try_install_app() {
    local name="$1" aur_pkg="$2" flatpak_id="$3"
    if pacman -Si "$aur_pkg" >/dev/null 2>&1; then
        echo "==> Ставлю $name (pacman: $aur_pkg)..."
        if sudo pacman -S --needed -- "$aur_pkg"; then
            return 0
        fi
    elif command -v paru >/dev/null 2>&1; then
        echo "==> Ставлю $name (paru: $aur_pkg)..."
        if paru -S --needed --noconfirm "$aur_pkg"; then
            return 0
        fi
    elif command -v yay >/dev/null 2>&1; then
        echo "==> Ставлю $name (yay: $aur_pkg)..."
        if yay -S --needed --noconfirm "$aur_pkg"; then
            return 0
        fi
    elif command -v flatpak >/dev/null 2>&1; then
        echo "==> Ставлю $name (flatpak: $flatpak_id)..."
        if flatpak install -y --noninteractive flathub "$flatpak_id"; then
            return 0
        fi
    else
        echo "!! Нет pacman-пакета, paru/yay и flatpak — $name не поставлю автоматически."
        return 1
    fi
    echo "!! $name не поставился автоматически. Вручную: paru -S $aur_pkg"
    echo "   или flatpak install flathub $flatpak_id"
    return 1
}

if ! command -v vesktop >/dev/null 2>&1; then
    try_install_app "Vesktop" "vesktop-bin" "dev.vencord.Vesktop" || true
fi

if [ "$WITH_DISCORD" = "1" ] && ! command -v discord >/dev/null 2>&1; then
    try_install_app "Discord" "discord" "com.discordapp.Discord" || true
fi

# --------------------------------------------- sway + проприетарный NVIDIA ---
# sway 1.12+ ругается на проприетарный драйвер NVIDIA (nvidia-drm) ошибкой
# «Proprietary GPU drivers are not supported by sway». Сам compositor на
# NVIDIA работает нормально; фикс — SWAY_UNSUPPORTED_GPU=true в
# /etc/environment. Логика вынесена в отдельный скрипт, его можно запустить
# и отдельно (например, на уже установленной системе):
#   ./scripts/fix-sway-nvidia.sh
# Написано с помощью Claude Code (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M)

# Фикс нужен только при проприетарном драйвере NVIDIA: на AMD/Intel писать
# переменную в /etc/environment незачем.
has_nvidia() {
    [ -e /proc/driver/nvidia/version ] && return 0
    if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi >/dev/null 2>&1; then
        return 0
    fi
    local f
    for f in /sys/bus/pci/devices/*/vendor; do
        if [ -r "$f" ] && grep -qi '^0x10de' "$f"; then
            return 0
        fi
    done
    return 1
}

if has_nvidia; then
    bash "$REPO/scripts/fix-sway-nvidia.sh"
else
    echo "==> NVIDIA не обнаружена — фикс sway не нужен, пропускаю."
fi

# ------------------------------------------------------------ проверка sway ----
# Конфиги на месте — проверяем, что sway их принимает (sway -C только парсит,
# не применяя). Ошибка здесь не прерывает установку: это могут быть локальные
# особенности (драйверы и т.п.) — покажем и пойдём дальше. Headless-бэкенд
# нужен даже для одной лишь проверки: иначе sway -C падает на «Unable to
# create backend» ещё до разбора конфига вне сессии (см. комментарии в CI).
if command -v sway >/dev/null 2>&1; then
    echo "==> Проверяю конфиг sway (sway -C)..."
    if ! WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
        sway -C -c "$HOME/.config/sway/config"; then
        echo "!! sway -C ругается на конфиг (установка не прервана)."
        echo "   Посмотри строки выше; поправь конфиг и проверь снова:"
        echo "   sway -C -c ~/.config/sway/config"
    fi
else
    echo "!! sway не установлен — пропуск проверки конфига."
fi

# ----------------------------------------------------------------- PATH ----

# fish: ~/.local/bin добавляется автоматически (fish_add_path в config.fish).
# bash/zsh — добавь вручную, если ещё нет:
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    echo "!! В PATH нет ~/.local/bin (в fish уже автоматически — см. config.fish)."
    echo "   Для bash/zsh: export PATH=\"\$HOME/.local/bin:\$PATH\" в ~/.bashrc / ~/.zshrc"
fi

# --------------------------------------------------------------- итог -----

cat <<'EOF'

Готово. Дальше:
  1. Перезайдите в сессию (или из tty: `sway`).
  2. Мониторы настраиваются автоматически: sway берёт предпочтительный режим
     каждого выхода. Режим/частоту/поворот меняйте на живой сессии:
     $mod+F2 → «Монитор». Если настройка должна держаться после перезагрузки
     (например, физически перевёрнутый монитор), создайте файл
     ~/.config/sway/config.local — он не в git и подключается из конфига sway:
       output <имя_выхода> mode 1920x1080@120Hz
       exec_always wlr-randr --output <имя_выхода> --transform 180
  3. Обновить конфиг: cd ~/dotfiles && git pull, затем $mod+Shift+c (перезагрузка sway).

Vesktop ставится автоматически (paru/yay/flatpak); Discord — только по флагу:
./install.sh --with-discord (подробности — README).
EOF

# Если какие-то пакеты не установились — говорим об этом честно и завершаемся с ошибкой.
if [ ${#MISSING_PKGS[@]} -gt 0 ]; then
    echo
    echo "!! Не все пакеты установились. Отсутствуют:"
    for p in "${MISSING_PKGS[@]}"; do
        echo "     - $p"
    done
    echo "  Конфиги установлены, но без этих пакетов часть функций не заработает"
    echo "  (например, waybar — панель, mako — уведомления)."
    echo "  Имя пакета можно найти через: pacman -Ss <часть имени>."
    echo "  Доустановка: sudo pacman -S <имена>."
    exit 1
fi

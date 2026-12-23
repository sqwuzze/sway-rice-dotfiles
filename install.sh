#!/usr/bin/env bash
# install.sh — установка dotfiles-интерфейса на CachyOS/Arch
#
# Установщик дорабатывался с помощью Claude Code
# (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M)
#
#   git clone https://github.com/sqwuzze/sway-rice-dotfiles ~/dotfiles
#   cd ~/dotfiles && ./install.sh
#
# Идемпотентно: существующие конфиги бэкапятся, повторный запуск безопасен.
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"

# ---------------------------------------------------------------- пакеты ---

PKGS=(
    # Compositor + панель + уведомления + лаунчеры + терминал
    sway waybar mako wofi fuzzel foot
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

# ------------------------------------------------- скрипты/утилиты в PATH ---

mkdir -p "$HOME/.local/bin"
ln -sfn "$REPO/bin/settings-menu" "$HOME/.local/bin/settings-menu"
echo "==> ~/.local/bin/settings-menu"

# ------------------------------------------------------------- шрифты ------

mkdir -p "$HOME/.local/share/fonts"
ln -sfn "$REPO/fonts/selawik" "$HOME/.local/share/fonts/selawik"
echo "==> Шрифт Selawik (замена Segoe UI) + fc-cache"
command -v fc-cache >/dev/null && fc-cache -f "$HOME/.local/share/fonts" || true

# ---------------------------------------------------------------- сервисы ---

echo "==> Включаю сервисы..."
sudo systemctl enable NetworkManager 2>/dev/null || true
sudo systemctl enable bluetooth     2>/dev/null || true
# PipeWire — пользовательские юниты; на свежих Arch включены по умолчанию,
# enable ничего не сломает.
systemctl --user enable pipewire pipewire-pulse wireplumber 2>/dev/null || true

# --------------------------------------------- версия waybar (drawer'ы) ------
# Панели используют drawer-группы (power-drawer/tray-drawer) — они требуют
# waybar 0.15+. На старых версиях панель может не запуститься; обходной путь —
# в docs/install-other-distros.md (раздел «Что может не работать»).
if command -v waybar >/dev/null 2>&1; then
    WB_VER=$(waybar --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1 || true)
    if [ -n "$WB_VER" ]; then
        LOWEST=$(printf '%s\n0.15\n' "$WB_VER" | sort -V | head -1)
        if [ "$LOWEST" != "0.15" ]; then
            echo "!! waybar $WB_VER старше 0.15: drawer-группы панелей требуют 0.15+ —"
            echo "   панель может не запуститься. Обходной путь:"
            echo "   docs/install-other-distros.md («Что может не работать»)."
        fi
    fi
fi

# ------------------------------------------------------------- opencode v2 ---
# Кнопка «OpenCode» на верхней панели и хоткей $mod+o запускают opencode
# (через unsloth start opencode). В extra Arch opencode уже второй мажорной
# версии; ставим его, если он отсутствует или версия старее второй —
# идемпотентно, повторный запуск ничего не трогает.
OC_VER="$(opencode --version 2>/dev/null || true)"
case "$OC_VER" in
    opencode\ v[2-9]*) ;;  # уже второй мажора — не трогаем
    *)
        echo "==> Ставлю opencode v2..."
        sudo pacman -S --needed -- opencode || echo \
            "!! pacman не поставил opencode. Альтернативы: официальный установщик" \
            "curl -fsSL https://opencode.ai/v2/install | bash или npm i -g @opencode/cli@latest"
        ;;
esac

# --------------------------------------------- sway + проприетарный NVIDIA ---
# sway 1.12+ ругается на проприетарный драйвер NVIDIA (nvidia-drm) ошибкой
# «Proprietary GPU drivers are not supported by sway». Сам compositor на
# NVIDIA работает нормально; фикс — SWAY_UNSUPPORTED_GPU=true в
# /etc/environment. Логика вынесена в отдельный скрипт, его можно запустить
# и отдельно (например, на уже установленной системе):
#   ./scripts/fix-sway-nvidia.sh
# Написано с помощью Claude Code (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M)

bash "$REPO/scripts/fix-sway-nvidia.sh"

# ----------------------------------------------------------------- PATH ----

if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    echo "!! В PATH нет ~/.local/bin. Добавьте:"
    echo "     bash/zsh: export PATH=\"\$HOME/.local/bin:\$PATH\" в ~/.bashrc / ~/.zshrc"
    echo "     fish:     fish_add_path ~/.local/bin в ~/.config/fish/config.fish"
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

Отдельно (не в этом скрипте, см. README):
  - Vesktop: paru -S vesktop-bin   (или flatpak)
  - Discord: paru -S discord       (или flatpak)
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

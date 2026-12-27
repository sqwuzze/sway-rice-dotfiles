#!/usr/bin/env bash
# install-mint.sh — установка dotfiles-интерфейса на Linux Mint (Ubuntu-based)
#
# apt-двойник install.sh: та же логика (бэкапы, симлинки, fish, шрифты, сервисы,
# waybar-legacy, проверка sway), но пакеты ставятся через apt.
# install.sh не трогает — этот скрипт для не-Arch дистрибутивов (Mint/Ubuntu/Debian).
#
#   git clone https://github.com/sqwuzze/sway-rice-dotfiles ~/dotfiles
#   cd ~/dotfiles && ./install-mint.sh
#
# ⚠️ Best-effort: на чистом Arch-путь тестировался install.sh; этот скрипт
# собран по docs/install-other-distros.md и может потребовать правок под
# конкретную версию Mint (имена пакетов). Недостающие пакеты скрипт не
# «проглатывает», а печатает в конце.
#
# Идемпотентно: существующие конфиги бэкапятся, повторный запуск безопасен.
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"

if ! command -v apt-get >/dev/null 2>&1; then
    echo "!! apt не найден — этот скрипт для Mint/Ubuntu/Debian." >&2
    echo "   На Arch/CachyOS используй ./install.sh" >&2
    exit 1
fi

# ---------------------------------------------------------------- пакеты ---
# Соответствие Arch -> Ubuntu/Mint: mako->mako-notifier, python-gobject->python3-gi,
# ttf-jetbrains-mono-nerd -> ставится вручную ниже (в apt его нет), fisher -> bootstrap ниже,
# xorg-xwayland -> xwayland, network-manager-applet -> network-manager-gnome.
PKGS=(
    sway waybar mako-notifier wofi fuzzel foot swaybg
    wl-clipboard cliphist grim slurp
    brightnessctl wlr-randr wdisplays
    swaylock swayidle
    pipewire pipewire-alsa pipewire-pulse wireplumber
    networkmanager network-manager-gnome bluez
    xdg-desktop-portal xdg-desktop-portal-wlr xwayland
    python3-gi
    fonts-noto fonts-noto-cjk fonts-noto-color-emoji
    fastfetch
    nautilus btop pulsemixer git unzip zip fish
)

echo "==> apt update..."
sudo apt-get update -qq || echo "!! apt update не удался — continuing, пакеты попробуем поставить из кэша"

echo "==> Устанавливаю пакеты..."
# Сначала одним заходом; при ошибке — поштучно, чтобы одно кривое имя не убило всё.
if ! sudo apt-get install -y --no-install-recommends "${PKGS[@]}"; then
    echo "!! Пакетный список не встал целиком — пробую по одному..."
    for p in "${PKGS[@]}"; do
        sudo apt-get install -y --no-install-recommends "$p" \
            || echo "   (пропущен: $p)"
    done
fi

MISSING_PKGS=()
for p in "${PKGS[@]}"; do
    dpkg -s "$p" >/dev/null 2>&1 || MISSING_PKGS+=("$p")
done

# ------------------------------------------------------------- шрифт иконок ---
# Waybar-иконки требуют Nerd Font; в apt jetbrains-mono-nerd нет, поэтому
# тянем официальный релиз nerd-fonts (идемпотентно, нужен интернет).
if ! fc-list 2>/dev/null | grep -qi 'JetBrainsMono Nerd Font'; then
    echo "==> Ставлю JetBrainsMono Nerd Font (иконки waybar)..."
    mkdir -p "$HOME/.local/share/fonts"
    if curl -fsSL -o /tmp/JetBrainsMono.zip \
        https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip; then
        unzip -oq /tmp/JetBrainsMono.zip -d "$HOME/.local/share/fonts/JetBrainsMono" \
            && rm -f /tmp/JetBrainsMono.zip \
            && echo "   ok" || echo "!! не распаковалось — иконки waybar могут быть квадратиками"
    else
        echo "!! не скачалось — иконки waybar могут быть квадратиками;"
        echo "   вручную: распакуй JetBrainsMono.zip в ~/.local/share/fonts/JetBrainsMono"
    fi
else
    echo "==> JetBrainsMono Nerd Font уже есть — пропускаю."
fi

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
if [ ! -e "$HOME/.config/waybar/model.sh" ]; then
    install -Dm755 "$REPO/.config/waybar/model.sh.stub" \
        "$HOME/.config/waybar/model.sh"
    echo "==> ~/.config/waybar/model.sh: заглушка (настоящий скрипт не найден)"
fi

# ------------------------------------------------------------------ fish ----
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
echo "==> fish: промпт + fastfetch установлены"

# fisher в apt нет — bootstrap官方ным сниппетом; плагины (nvm.fish) из fish_plugins.
if ! fish -c 'type -q fisher' >/dev/null 2>&1; then
    echo "==> Ставлю fisher (bootstrap)..."
    fish -c 'curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source && fisher install jorgebucaran/fisher' \
        || echo "!! fisher не поставился — плагины fish вручную: fish -c 'fisher update'"
fi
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
fi

# ------------------------------------------------- скрипты/утилиты в PATH ---

mkdir -p "$HOME/.local/bin"
ln -sfn "$REPO/bin/settings-menu" "$HOME/.local/bin/settings-menu"
echo "==> ~/.local/bin/settings-menu"

# ------------------------------------------------------------- шрифты ------

mkdir -p "$HOME/.local/share/fonts"
ln -sfn "$REPO/fonts/selawik" "$HOME/.local/share/fonts/selawik"
echo "==> Шрифт Selawik + fc-cache"
if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$HOME/.local/share/fonts" || true
fi

# ---------------------------------------------------------------- сервисы ---

echo "==> Включаю сервисы..."
if [ -d /run/systemd/system ]; then
    sudo systemctl enable NetworkManager 2>/dev/null || true
    sudo systemctl enable bluetooth     2>/dev/null || true
    systemctl --user enable pipewire pipewire-pulse wireplumber 2>/dev/null || true
else
    echo "!! systemd не обнаружен — включи сервисы вручную."
fi

# --------------------------------------------- версия waybar (drawer'ы) ------
if command -v waybar >/dev/null 2>&1; then
    WB_VER=$(waybar --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1 || true)
    if [ -n "$WB_VER" ]; then
        LOWEST=$(printf '%s\n0.15\n' "$WB_VER" | sort -V | head -1)
        if [ "$LOWEST" != "0.15" ]; then
            echo "!! waybar $WB_VER старше 0.15: drawer-группы требуют 0.15+ —"
            echo "   запускаю обходной путь: scripts/waybar-legacy.sh"
            bash "$REPO/scripts/waybar-legacy.sh" || echo \
                "!! waybar-legacy.sh не удался — см. docs/install-other-distros.md."
        fi
    fi
fi

# ------------------------------------------------------- NVIDIA (гибрид) -----
# На гибридных ноутбуках (iGPU + NVIDIA) открытый nouveau занимает дискретку и
# путается с Wayland-сессией. Blacklist nouveau — дискретка спит, экран тянет
# iGPU (amdgpu/i915). Только если NVIDIA-чип вообще есть в системе.
has_nvidia() {
    local f
    for f in /sys/bus/pci/devices/*/vendor; do
        if [ -r "$f" ] && grep -qi '^0x10de' "$f"; then
            return 0
        fi
    done
    return 1
}

BL=/etc/modprobe.d/blacklist-nouveau-mint.conf
if has_nvidia; then
    if [ ! -f "$BL" ]; then
        echo "==> NVIDIA-чип обнаружен: blacklist nouveau (дискретка пусть спит)..."
        printf '# добавлено install-mint.sh: гибридный ноут, iGPU рисует экран\nblacklist nouveau\noptions nouveau modeset=0\n' \
            | sudo tee "$BL" >/dev/null
        echo "   (отменить: sudo rm $BL && sudo update-initramfs -u)"
    else
        echo "==> blacklist nouveau уже на месте — пропускаю."
    fi
else
    echo "==> NVIDIA не обнаружена — blacklist не нужен."
fi

# ------------------------------------------------------------- opencode v2 ---
OC_VER="$(opencode --version 2>/dev/null || true)"
OC_MAJOR="$(printf '%s\n' "$OC_VER" | grep -oE '[0-9]+' | head -1 || true)"
case "$OC_MAJOR" in
    ''|[01])
        echo "==> Ставлю opencode v2 (официальный установщик)..."
        curl -fsSL https://opencode.ai/v2/install | bash \
            || echo "!! opencode не поставился. Альтернативы: npm i -g @opencode/cli@latest"
        ;;
    *)
        echo "==> opencode уже второй мажорной версии — пропускаю."
        ;;
esac

# ------------------------------------------------------------- Vesktop -------
# На 4-ГБ машинах Electron-клиент тяжёл — по умолчанию НЕ ставим (кнопка ◈
# на панели просто молчит). Поставить осознанно: flatpak install flathub dev.vencord.Vesktop
if command -v flatpak >/dev/null 2>&1 && [ "${WITH_VESKTOP:-0}" = "1" ]; then
    flatpak install -y --noninteractive flathub dev.vencord.Vesktop || true
else
    echo "==> Vesktop пропускаю (4 ГБ); при желании: flatpak install flathub dev.vencord.Vesktop"
fi

# ------------------------------------------------------------ проверка sway ----
if command -v sway >/dev/null 2>&1; then
    echo "==> Проверяю конфиг sway (sway -C)..."
    if ! WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
        sway -C -c "$HOME/.config/sway/config"; then
        echo "!! sway -C ругается на конфиг (установка не прервана)."
        echo "   Скорее всего версия sway в Mint старее фич из конфига —"
        echo "   пришли вывод, поправим (или соберём sway посвежее)."
    fi
else
    echo "!! sway не установлен — пропуск проверки конфига."
fi

# ----------------------------------------------------------------- PATH ----
if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    echo "!! В PATH нет ~/.local/bin (в fish уже автоматически — см. config.fish)."
fi

# ----------------------------------------------------------------- итог -----
cat <<'EOF'

Готово. Дальше:
  1. Выйди из сессии и на экране логина выбери сессию «sway» (значок/шестерёнка
     выбора сессии), либо из tty: Ctrl+Alt+F2 -> логин -> sway.
  2. Привычный Xfce никуда не делся — переключение сессией при логине.
  3. Обновить конфиг: cd ~/dotfiles && git pull, затем $mod+Shift+c.
EOF

if [ ${#MISSING_PKGS[@]} -gt 0 ]; then
    echo
    echo "!! Не все пакеты установились. Отсутствуют:"
    for p in "${MISSING_PKGS[@]}"; do
        echo "     - $p"
    done
    echo "  Ищи точные имена: apt search <часть имени>; доустановка: sudo apt install <имена>."
    exit 1
fi

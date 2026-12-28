#!/usr/bin/env bash
# battery.sh — модуль батареи для waybar (актуально для ноутбуков).
# На десктопе (нет /sys/class/power_supply/BAT*) модуль скрывается через
# условие "exec-if" в waybar/config — этот скрипт на всякий случай тоже
# выходит с ошибкой и ничего не печатает.
# Вывод: JSON для waybar — text (иконка + заряд), tooltip, class (цвет в style.css).
# Иконки — глифы JetBrainsMono Nerd Font (шрифт ставится install.sh). Не emoji:
# 🔋/🔌 (U+1F50B/U+1F50C) в этом шрифте нет и отрисовались бы как □.
#
# Написано с помощью Claude Code (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M)
set -eu

BAT=""
for d in /sys/class/power_supply/BAT*; do
    if [ -d "$d" ]; then
        BAT="$d"
        break
    fi
done
# Батареи нет — выходим с ошибкой (модуль скрывается exec-if'ом в config)
[ -n "$BAT" ] || exit 1

CAP=$(cat "$BAT/capacity" 2>/dev/null || echo 0)
case "$CAP" in
    ''|*[!0-9]*) CAP=0 ;;
esac
ST=$(cat "$BAT/status" 2>/dev/null || echo "Unknown")

# Глифы (JetBrainsMono Nerd Font, проверены по cmap шрифта):
#   U+F0080 — батарея (разряд);  U+F0083 — батарея с «!» (заряд низкий);
#   U+F0084 — батарея с молнией (заряжается);  U+F0091 — батарея с «?» (неизвестно)
# (в $'...' для 5-значных кодов — \U с восемью hex-цифрами: \u съест только четыре)
ICON=$'\U000f0080'
CLASS="discharging"
RUS="Разряжается"
case "$ST" in
    Charging)
        ICON=$'\U000f0084'
        CLASS="charging"
        RUS="Заряжается"
        ;;
    Full)
        CLASS="full"
        RUS="Заряжена, подключена к питанию"
        ;;
    "Not charging")
        RUS="Подключено к питанию, не заряжается"
        ;;
    Unknown)
        ICON=$'\U000f0091'
        RUS="Статус неизвестен"
        ;;
esac
# Разряд и заряд ≤ 20% — иконка-предупреждение
if [ "$ST" = "Discharging" ] && [ "$CAP" -le 20 ]; then
    ICON=$'\U000f0083'
    CLASS="low"
fi

printf '{"text": "%s %s%%", "tooltip": "Батарея: %s%% — %s", "class": "%s"}\n' \
    "$ICON" "$CAP" "$CAP" "$RUS" "$CLASS"

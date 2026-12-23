#!/usr/bin/env bash
# waybar-legacy.sh — обходной путь для waybar старше 0.15 (без drawer-групп).
#
# Конфиг панелей использует drawer-группы (group/power-drawer, group/tray-drawer):
# waybar 0.15+ их понимает, старый — не может разобрать конфиг, и панель не
# запускается. Скрипт:
#
#   1. разворачивает drawer-группы в обычные списки модулей (python3; конфиг —
#      строгий JSON, так что результат гарантированно валиден);
#   2. пишет его в ~/.config/waybar/config.legacy — оригинальный конфиг не
#      меняется (config.legacy в .gitignore, в git не попадает);
#   3. дописывает в ~/.config/sway/config.local перебивку запуска:
#      exec_always с waybar -c config.legacy (идемпотентно, по маркеру).
#      config.local подключается в конце конфига sway, поэтому наш exec_always
#      выполнится после основного: старый waybar на основном конфиге сам
#      упадёт (не может распарсить), а наш запустит упрощённый.
#
# Запуск: ./scripts/waybar-legacy.sh
# install.sh вызывает его сам, если waybar старше 0.15; на других
# дистрибутивах — вручную (нужны только bash и python3), см.
# docs/install-other-distros.md.
#
# Откат (когда обновишь waybar до 0.15+): убери строки с config.legacy из
# ~/.config/sway/config.local и удали ~/.config/waybar/config.legacy.
#
# Написано с помощью Claude Code (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M)
set -euo pipefail

WAYBAR_DIR="$HOME/.config/waybar"
SWAY_DIR="$HOME/.config/sway"
SRC="$WAYBAR_DIR/config"
DST="$WAYBAR_DIR/config.legacy"
CONFIG_LOCAL="$SWAY_DIR/config.local"

if [ ! -f "$SRC" ]; then
    echo "!! $SRC не найден — сначала поставь конфиги (install.sh)." >&2
    exit 1
fi
if ! command -v python3 >/dev/null 2>&1; then
    echo "!! Нужен python3 (для разбора JSON-конфига waybar)." >&2
    exit 1
fi

python3 - "$SRC" "$DST" <<'PYEOF'
import json
import sys

src, dst = sys.argv[1], sys.argv[2]
with open(src, encoding="utf-8") as f:
    bars = json.load(f)

# Модули-украшения внутри drawer'ов (стрелки и разделитель ящика) без drawer'а
# бессмысленны — не разворачиваем их (так же описано в docs/install-other-distros.md).
SKIP_PREFIXES = ("custom/arrow", "custom/sep-drawer")


def is_group(bar, key):
    group = bar.get(key)
    return isinstance(group, dict) and isinstance(group.get("modules"), list)


for bar in bars:
    if not isinstance(bar, dict):
        continue
    for side in ("modules-left", "modules-center", "modules-right"):
        mods = bar.get(side)
        if not isinstance(mods, list):
            continue
        expanded = []
        for m in mods:
            if is_group(bar, m):
                expanded.extend(
                    x for x in bar[m]["modules"] if not x.startswith(SKIP_PREFIXES)
                )
            else:
                expanded.append(m)
        bar[side] = expanded
    for k in [k for k in bar if k.startswith("group/")]:
        del bar[k]

with open(dst, "w", encoding="utf-8") as f:
    json.dump(bars, f, indent=4, ensure_ascii=False)
    f.write("\n")
PYEOF

echo "==> $DST записан (drawer-группы развёрнуты в обычные модули)."

# Перебивка запуска sway (идемпотентно: маркер — упоминание config.legacy).
mkdir -p "$SWAY_DIR"
touch "$CONFIG_LOCAL"
if grep -q "config\.legacy" "$CONFIG_LOCAL"; then
    echo "==> $CONFIG_LOCAL: перебивка уже есть — не трогаю."
else
    cat >> "$CONFIG_LOCAL" <<'EOF'

# waybar-legacy.sh: waybar < 0.15 не понимает drawer-группы — запускаем
# упрощённый конфиг вместо основного. Когда обновишь waybar до 0.15+,
# удали эти строки (и файл config.legacy).
exec_always sh -c 'pkill waybar; exec waybar -c "$HOME/.config/waybar/config.legacy"'
EOF
    echo "==> $CONFIG_LOCAL: дописан запуск waybar -c config.legacy."
fi

echo
echo "Готово. Перезагрузи sway: \$mod+Shift+c или swaymsg reload."
echo "Откат (на waybar 0.15+): убери строки с config.legacy из $CONFIG_LOCAL"
echo "и удали $DST."
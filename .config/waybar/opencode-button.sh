#!/bin/sh
# opencode-button.sh — обёртка кнопки «▣» (статус модели OpenCode) с
# анимациями загрузки/выгрузки.
#
# Модуль custom/opencode в конфиге waybar запускается в «потоковом» режиме
# (без `interval`): waybar читает stdout длинноживущего процесса построчно,
# каждая строка — новый кадр (так же работает спиннер нижней панели).
#
#   status  — бесконечный цикл: в состоянии idle отдаёт вывод model.sh
#             (кешируется на 5 секунд); в состояниях loading/unloading
#             выдаёт кадры спиннера («|/-\», как у нижнего спиннера) и
#             раз в ~2 секунды опрашивает model.sh status, пока состояние
#             не сменится (модель загрузилась/выгрузилась) или не выйдет
#             таймаут.
#   start   — ЛКМ по кнопке и $mod+o: если модель не загружена, ставит
#             состояние loading и делегирует model.sh.
#   unload  — ПКМ: состояние unloading ставится ДО запроса (model.sh
#             блокируется до ответа сервера, поэтому показывать анимацию
#             уже после успеха нечего); при отказе (например 409 — модель
#             занята генерацией) model.sh сам уведомит, состояние снимется.
#
# Настоящий model.sh (~/.config/waybar/model.sh, содержит ключ API — в
# репозиторий не входит) не изменяется: вся логика состояний здесь. Если
# model.sh — заглушка (model.sh.stub) или его нет, кнопка работает без
# анимаций (заглушка уведомляет по клику). Состояние — файлы в подкаталоге
# opencode-button в $XDG_RUNTIME_DIR (чистятся при перезагрузке); весь цикл
# — один потоковый процесс waybar, отдельных демонов нет. Поток
# перезапускается waybar'ом через `restart-interval` в конфиге.
#
# Написано с помощью Claude Code (модель: unsloth/Qwen4-35B-A3B-GGUF, UD-Q4_K_M)
set -u

DIR=$(cd "$(dirname "$(readlink -f "$0")")" && pwd)
MODEL_SH="$DIR/model.sh"
STUB="$DIR/model.sh.stub"
# состояние — в отдельном подкаталоге (файлы state/frame/cache не должны
# конфликтовать с содержимым XDG_RUNTIME_DIR)
if [ -n "${XDG_RUNTIME_DIR:-}" ]; then
    STATE_DIR="$XDG_RUNTIME_DIR/opencode-button"
else
    STATE_DIR="/tmp/opencode-button-$(id -u)"
fi
# кадр-бэкшэш в JSON обязан быть экранирован как \\ (отрисовывается как \);
# берём через восьмиричный printf, чтобы не ловить SC1003
FRAME_BS=$(printf '\134\134')
LOAD_TIMEOUT=600    # предел анимации загрузки, сек; сама загрузка в
                    # терминале может идти дольше — кнопка просто вернётся
                    # в idle и потом загорится, когда API сообщит о модели
UNLOAD_TIMEOUT=30   # предел анимации выгрузки, сек

notify() {
    command -v notify-send >/dev/null 2>&1 && notify-send "unsloth" "$1"
    return 0
}

# model.sh отсутствует или является заглушкой (тогда анимации не нужны)
is_stub() {
    [ -e "$MODEL_SH" ] || return 0
    [ -f "$STUB" ] && cmp -s "$MODEL_SH" "$STUB" && return 0
    return 1
}

# значение «class» из JSON model.sh («» если его нет)
json_class() {
    printf '%s\n' "$1" | sed -n 's/.*"class":"\([a-zA-Z_-]*\)".*/\1/p' | head -n1
}

read_state() {
    s=$(cat "$STATE_DIR/state" 2>/dev/null) || s=""
    case "$s" in
        loading | unloading) printf '%s\n' "$s" ;;
        *) printf 'idle\n' ;;
    esac
}

set_state() {
    mkdir -p "$STATE_DIR"
    printf '%s\n' "$1" > "$STATE_DIR/state"
    date +%s > "$STATE_DIR/state.ts"
    printf '0\n' > "$STATE_DIR/frame"
}

case "${1:-status}" in
status)
    mkdir -p "$STATE_DIR"
    last=""
    while :; do
        now=$(date +%s)
        state=$(read_state)

        case "$state" in
        loading | unloading)
            # опрашиваем model.sh раз в ~2 секунды
            poll=$(cat "$STATE_DIR/poll.ts" 2>/dev/null) || poll=0
            if [ $(( now - poll )) -ge 2 ]; then
                printf '%s\n' "$now" > "$STATE_DIR/poll.ts"
                out=$("$MODEL_SH" status 2>/dev/null) || out=""
                if [ -n "$out" ]; then
                    printf '%s\n' "$out" > "$STATE_DIR/cache"
                    date +%s > "$STATE_DIR/cache.ts"
                fi
                class=$(json_class "$out")
                if { [ "$state" = loading ] && [ "$class" = loaded ]; } ||
                   { [ "$state" = unloading ] && [ "$class" = idle ]; }; then
                    # цель достигнута — возвращаемся в idle
                    set_state idle
                    [ "$state" = loading ] && notify "Модель загружена"
                    state=idle
                else
                    # таймаут: анимация прекращается (загрузка/выгрузка в
                    # терминале и API могут идти дальше — источник истины
                    # там, а не здесь)
                    limit=$LOAD_TIMEOUT
                    [ "$state" = unloading ] && limit=$UNLOAD_TIMEOUT
                    st=$(cat "$STATE_DIR/state.ts" 2>/dev/null) || st=$now
                    if [ $(( now - st )) -ge "$limit" ]; then
                        set_state idle
                        state=idle
                    fi
                fi
            fi
            # состояние могло измениться выше или кликом — перечитываем
            state=$(read_state)
            case "$state" in
            loading | unloading)
                f=$(cat "$STATE_DIR/frame" 2>/dev/null) || f=0
                f=$(( f + 1 ))
                printf '%s\n' "$f" > "$STATE_DIR/frame"
                case $(( f % 4 )) in
                    0) c='|' ;;
                    1) c='/' ;;
                    2) c='-' ;;
                    *) c="$FRAME_BS" ;;
                esac
                if [ "$state" = loading ]; then
                    tip="загрузка модели…"
                else
                    tip="выгрузка модели…"
                fi
                printf '{"text":"%s","class":"%s","tooltip":"%s"}\n' \
                    "$c" "$state" "$tip"
                sleep 0.2
                continue
                ;;
            esac
            ;;
        esac

        # idle: отдаём вывод model.sh (кеш на 5 секунд, без изменений —
        # не печатаем, чтобы не будить waybar)
        ts=$(cat "$STATE_DIR/cache.ts" 2>/dev/null) || ts=0
        if [ ! -s "$STATE_DIR/cache" ] || [ $(( now - ts )) -ge 5 ]; then
            if [ -x "$MODEL_SH" ]; then
                out=$("$MODEL_SH" status 2>/dev/null) || out=""
            else
                out=""
            fi
            if [ -n "$out" ]; then
                printf '%s\n' "$out" > "$STATE_DIR/cache"
            else
                printf '%s\n' '{"text":"▣","class":"idle","tooltip":"model.sh не найден — запустите install.sh"}' \
                    > "$STATE_DIR/cache"
            fi
            date +%s > "$STATE_DIR/cache.ts"
        fi
        out=$(cat "$STATE_DIR/cache" 2>/dev/null) || out=""
        if [ "$out" != "$last" ]; then
            printf '%s\n' "$out"
            last="$out"
        fi
        sleep 0.5
    done
    ;;

start)
    if [ ! -x "$MODEL_SH" ]; then
        notify "model.sh не найден — запустите install.sh"
        exit 0
    fi
    if is_stub; then
        # заглушка сама уведомит, что не настроена — анимации не будет
        exec "$MODEL_SH" start
    fi
    # модель уже загружена — model.sh просто запустит opencode, без анимации
    out=$("$MODEL_SH" status 2>/dev/null) || out=""
    if [ "$(json_class "$out")" = loaded ]; then
        exec "$MODEL_SH" start
    fi
    set_state loading
    exec "$MODEL_SH" start
    ;;

unload)
    if [ ! -x "$MODEL_SH" ]; then
        notify "model.sh не найден — запустите install.sh"
        exit 0
    fi
    if is_stub; then
        exec "$MODEL_SH" unload
    fi
    out=$("$MODEL_SH" status 2>/dev/null) || out=""
    if [ "$(json_class "$out")" != loaded ]; then
        # выгружать нечего — model.sh сам объяснит почему
        exec "$MODEL_SH" unload
    fi
    # анимация идёт ВО ВРЕМЯ выгрузки: состояние ставим ДО запроса —
    # model.sh блокируется до ответа сервера, и после успеха показывать
    # уже нечего. При отказе (например 409 — модель занята генерацией)
    # model.sh сам уведомит, а состояние снимаем
    set_state unloading
    if ! "$MODEL_SH" unload; then
        set_state idle
    fi
    ;;

*)
    echo "Использование: $0 status|start|unload" >&2
    exit 2
    ;;
esac
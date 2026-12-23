#!/usr/bin/env python3
# Индикатор MPRIS для waybar. Не демон: waybar запускает его по интервалу,
# процесс живёт миллисекунды. Чистый D-Bus через Gio — без playerctl/доп. пакетов.
# Использование: media.sh                    -> напечатать JSON для waybar
#              media.sh playpause|next|prev -> команда плееру
import gi, sys, json
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

bus = Gio.bus_get_sync(Gio.BusType.SESSION, None)
MPRIS = "org.mpris.MediaPlayer2."
PATH = "/org/mpris/MediaPlayer2"
IFACE = "org.mpris.MediaPlayer2.Player"
PLAY, PAUSE = "\uf04b", "\uf04c"   # Nerd Font: play / pause (nf-fa-play / nf-fa-pause)

def call(dest, path, iface, method, params=None, ret=None):
    return bus.call_sync(dest, path, iface, method, params, ret,
                         Gio.DBusCallFlags.NONE, 400, None)

def players():
    try:
        res = call("org.freedesktop.DBus", "/org/freedesktop/DBus",
                   "org.freedesktop.DBus", "ListNames", None, GLib.VariantType("(as)"))
    except GLib.Error:
        return []
    # mpris-proxy — это BT-мост, не плеер: исключаем
    return [n for n in res.unpack()[0]
            if n.startswith(MPRIS) and "proxy" not in n]

def prop(name, key):
    try:
        res = call(name, PATH, "org.freedesktop.DBus.Properties", "Get",
                   GLib.Variant("(ss)", (IFACE, key)), GLib.VariantType("(v)"))
        # в этой сборке PyGObject unpack() уже разворачивает вложенный Variant
        return res.unpack()[0]
    except GLib.Error:
        return None

def pick():
    best = None
    for n in players():
        st = prop(n, "PlaybackStatus")
        if st == "Playing":
            return n
        if st in ("Playing", "Paused") and best is None:
            best = n
    return best

def emit(text, cls, tip):
    print(json.dumps({"text": text, "class": cls, "tooltip": tip}, ensure_ascii=False))

def main():
    action = sys.argv[1] if len(sys.argv) > 1 else None
    p = pick()
    if not p:
        if not action:
            emit("—", "none", "Ничего не играет")
        return
    if action:
        m = {"playpause": "PlayPause", "next": "Next", "prev": "Previous"}
        try:
            call(p, PATH, IFACE, m[action])
        except GLib.Error:
            pass
        return
    st = prop(p, "PlaybackStatus") or "Stopped"
    md = prop(p, "Metadata") or {}
    title = md.get("xesam:title") or "—"
    artists = md.get("xesam:artist") or []
    artist = artists[0] if artists else ""
    tip = f"{title}" + (f" — {artist}" if artist else "")
    if len(tip) > 40:
        tip = tip[:39] + "…"
    icon = PLAY if st == "Playing" else PAUSE
    emit(f"{icon} {tip}", "playing" if st == "Playing" else "paused", tip)

if __name__ == "__main__":
    main()

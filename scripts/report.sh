#!/bin/sh
# The window's part of Solwind's diagnostic report (solwind report asks for it: solwind-quickshell report): what the
# window needs, its tray icon's unit and the newest log. Printed, not written to a file. Read only; works without
# Solwind, Quickshell or a desktop. Your user name can be in it (paths): solwind report takes that out, use it to share.
# Usage: report.sh <app folder>
app=$1
have() { command -v "$1" >/dev/null 2>&1; }

printf 'Solwind-quickshell %s (%s)\n' "$(cat "$app/VERSION" 2>/dev/null)" "$app"
if have qs; then printf 'Quickshell: %s\n' "$(qs --version 2>&1 | head -1)"; else echo 'Quickshell: NOT FOUND (no qs command)'; fi
have pacman && printf 'Packages: %s\n' "$(pacman -Q quickshell quickshell-git caelestia-shell python-gobject 2>/dev/null | tr '\n' ' ')"
qml=$(qtpaths6 --query QT_INSTALL_QML 2>/dev/null)
qml=${qml:-/usr/lib/qt6/qml}
[ -d "$qml/Caelestia" ] && echo 'Caelestia QML plugin: found' || echo "Caelestia QML plugin: NOT FOUND ($qml/Caelestia)"
if have python3 && python3 -I -c 'import gi; gi.require_version("Gio", "2.0")' 2>/dev/null; then echo 'PyGObject: ok'
else echo 'PyGObject: missing (no tray icon)'; fi
if have systemctl; then
    printf 'solwind-tray.service: %s\n' "$(systemctl --user show \
        -p LoadState,ActiveState,SubState,Result,NRestarts,ExecMainStatus,ActiveEnterTimestamp solwind-tray.service 2>/dev/null | tr '\n' ' ')"
fi
if have journalctl; then
    printf "\n--- The tray icon's log since this boot (last 40 lines)\n"
    journalctl --user -b -u solwind-tray.service -n 40 --no-pager --no-hostname -o short-monotonic 2>&1
fi

# The newest log of the window app (an instance whose lock file names .../solwind-quickshell/shell.qml, or 1.1.0's
# .../solwind/shell.qml); Quickshell keeps them until reboot
logs=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/quickshell/by-id
if have qs && [ -d "$logs" ]; then
    for d in $(ls -dt "$logs"/* 2>/dev/null); do
        [ -f "$d/log.qslog" ] || continue
        tr -d '\000' < "$d/instance.lock" 2>/dev/null | grep -qiE 'solwind(-quickshell)?/shell\.qml' || continue
        printf '\n--- Window log (%s, last 80 lines)\n' "$(date -r "$d/log.qslog" '+%Y-%m-%d %H:%M')"
        qs log -t 80 "$d/log.qslog" 2>&1
        exit 0
    done
fi
printf '\n(no window log found; they are cleared on reboot)\n'

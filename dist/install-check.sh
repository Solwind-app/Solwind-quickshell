#!/bin/sh
# Checks for the Makefile, so make install / make uninstall never change the files of a running window app, or another
# program's files, and the messages after them. Only reads. Not run for packaging (DESTDIR).
# Usage: sh dist/install-check.sh install|uninstall|installed|removed <prefix> [1 = the menu folder is new]
set -u
mode=$1
prefix=$2
apps_new=${3:-}
std=""; case "$prefix" in /usr|/usr/local) std=1 ;; esac
app=$prefix/share/solwind-quickshell

# Message language: SOLWIND_LANG, else the language chosen in the app (the user's, as root the one who asked), else
# the system locale
home=$HOME
if [ "$(id -u)" = 0 ] && [ -n "${SUDO_USER:-}" ]; then home=$(getent passwd "$SUDO_USER" | cut -d: -f6); fi
lang=${SOLWIND_LANG:-}
settings=${home:-/nonexistent}/.config/solwind/settings.json
[ "$(id -u)" = 0 ] || settings=${XDG_CONFIG_HOME:-$HOME/.config}/solwind/settings.json
if [ -z "$lang" ]; then
    grep -q '"lang": *"tr"' "$settings" 2>/dev/null && lang=tr
    grep -q '"lang": *"en"' "$settings" 2>/dev/null && lang=en
fi
[ -n "$lang" ] || case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in tr*) lang=tr ;; *) lang=en ;; esac
t() { if [ "$lang" = tr ]; then printf '%s\n' "$2"; else printf '%s\n' "$1"; fi; }
real_path() { readlink -f "$1" 2>/dev/null || printf '%s\n' "$1"; }
again="sudo make $mode"; [ "$prefix" = /usr/local ] || again="$again PREFIX=$prefix"

# Without root, the folders must be writable
need_rights() {
    [ "$(id -u)" = 0 ] && return 0
    _d=$prefix
    while [ ! -e "$_d" ]; do _d=$(dirname "$_d"); done
    [ -w "$_d" ] && return 0
    t "This changes files under $prefix: run it with sudo ($again)." "Bu, $prefix altındaki dosyaları değiştirir: sudo ile çalıştır ($again)."
    exit 1
}
# Is the installed window app running (for any user)? The folder qs was started with (-p). Without pgrep it can't tell.
not_running() {
    if ! command -v pgrep >/dev/null 2>&1; then
        t "pgrep (procps) is needed to check that the window app isn't running; install it, then run $again again." \
          "Pencere uygulamasının çalışmadığını denetlemek için pgrep (procps) gerekli; kur, sonra $again komutunu yeniden çalıştır."
        exit 1
    fi
    _want=$(real_path "$app")
    _r=$(for _p in $(pgrep -x 'qs|quickshell' 2>/dev/null); do
        tr '\0' '\n' < "/proc/$_p/cmdline" 2>/dev/null | awk 'prev == "-p" || prev == "--path" { print; exit } { prev = $0 }'
    done | while IFS= read -r _d; do
        _d=${_d%/}; _d=${_d%/shell.qml}
        [ "$(real_path "$_d")" = "$_want" ] && printf '%s\n' "$_d"
    done | head -n 1)
    [ -z "$_r" ] && return 0
    t "The window app is running from $_r. Quit it first (solwind-quickshell quit, or close it and turn the tray icon off), then run $again again." \
      "Pencere uygulaması şu an $_r klasöründen çalışıyor. Önce kapat (solwind-quickshell quit, ya da pencereyi kapatıp tepsi simgesini kapat), sonra $again komutunu yeniden çalıştır."
    exit 1
}
# The package that owns a file, if a package manager knows it (a distro package must be removed with its tool)
package_of() {
    if command -v pacman >/dev/null 2>&1; then pacman -Qqo "$1" 2>/dev/null
    elif command -v dpkg >/dev/null 2>&1; then dpkg -S "$1" 2>/dev/null | cut -d: -f1
    elif command -v rpm >/dev/null 2>&1; then rpm -qf "$1" 2>/dev/null; fi
    return 0
}

case $mode in
install|uninstall)
    need_rights
    _pkg=$(package_of "$prefix/bin/solwind-quickshell")
    if [ -n "$_pkg" ]; then
        t "Solwind-quickshell under $prefix comes from the package $_pkg; use the package manager, or another PREFIX." \
          "$prefix altındaki Solwind-quickshell $_pkg paketinden geliyor; paket yöneticisini kullan ya da başka bir PREFIX seç."
        exit 1
    fi
    not_running
    if [ "$mode" = install ]; then
        # A 'solwind-quickshell' command of another program is not overwritten
        if [ -e "$prefix/bin/solwind-quickshell" ] && ! head -n 2 "$prefix/bin/solwind-quickshell" 2>/dev/null | grep -q '^# Solwind-quickshell launcher'; then
            t "$prefix/bin/solwind-quickshell already exists and isn't this app's; it is not overwritten. Nothing was installed." \
              "$prefix/bin/solwind-quickshell zaten var ve bu uygulamanın değil; üzerine yazılmaz. Hiçbir şey kurulmadı."
            exit 1
        fi
        # What the window needs: only said (the files can be installed without them)
        _miss=""
        command -v solwind >/dev/null 2>&1 || [ -x "$prefix/bin/solwind" ] || _miss="$_miss Solwind(https://github.com/Solwind-app/Solwind)"
        command -v qs >/dev/null 2>&1 || _miss="$_miss quickshell"
        [ -d /usr/lib/qt6/qml/Caelestia ] || _miss="$_miss caelestia-shell"
        python3 -c 'import gi' >/dev/null 2>&1 || _miss="$_miss python-gobject(tray)"
        if [ -n "$_miss" ]; then
            t "Note: missing:$_miss. The window doesn't open without them." "Not: eksik:$_miss. Pencere bunlarsız açılmaz."
        fi
    fi
    ;;
installed)
    echo
    t "Solwind-quickshell is installed under $prefix." "Solwind-quickshell $prefix altına kuruldu."
    if [ -n "$std" ]; then
        t "  Open: solwind-quickshell   (or 'Solwind' in the app menu)" "  Açmak: solwind-quickshell   (ya da uygulama menüsünden 'Solwind')"
        if [ -n "$apps_new" ]; then
            # (Quickshell's desktop entry monitor skips folders that don't exist when it starts: desktopentrymonitor.cpp)
            t "  $prefix/share/applications is new: the app menu shows Solwind after you log in again (or restart the shell)." \
              "  $prefix/share/applications yeni oluştu: uygulama menüsü Solwind'i yeniden oturum açınca (ya da kabuğu yeniden başlatınca) gösterir."
        fi
    else
        t "  Open: $prefix/bin/solwind-quickshell ($prefix isn't a standard place: the menu entry and the tray icon's unit may not be found)" \
          "  Açmak: $prefix/bin/solwind-quickshell ($prefix standart bir yer değil: menü kaydı ve tepsi simgesinin birimi bulunmayabilir)"
    fi
    t "  The tray icon starts with Solwind's background service (solwind.service): systemctl --user daemon-reload" \
      "  Tepsi simgesi Solwind'in arka plan servisiyle (solwind.service) başlar: systemctl --user daemon-reload"
    ;;
removed)
    echo
    t "Solwind-quickshell removed (Solwind and your settings stay)." "Solwind-quickshell kaldırıldı (Solwind ve ayarların duruyor)."
    ;;
esac
exit 0

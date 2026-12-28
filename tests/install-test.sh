#!/bin/sh
# Installation test: make install / uninstall into a throw-away DESTDIR, without root.
#   tests/install-test.sh [<checkout>]     (default: the one this script is in; it must be a git checkout)
# What must be installed is every file git knows (or would add) under app_dirs, and what expected_files writes out:
# a file that is missing, added or has other permissions fails the test. Not covered: everything make does only
# without a DESTDIR (dist/install-check.sh).
set -u

die() { echo "install-test: $*" >&2; exit 2; }

[ "$(id -u)" != 0 ] || die "run it as an ordinary user, never as root"
src=$(cd "${1:-$(dirname "$0")/..}" && pwd) || die "no such checkout"
[ -f "$src/Makefile" ] || die "no Makefile in $src"

# Nothing from the caller may change where make writes, or reach the real settings
unset MAKEFLAGS MFLAGS MAKEOVERRIDES GNUMAKEFLAGS MAKEFILES DESTDIR PREFIX SOLWIND_QS_DIR GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

work=$(mktemp -d "${TMPDIR:-/tmp}/solwind-install-XXXXXX") || die "no temporary folder: nothing done"
# Without a DESTDIR make writes to the real system: it has to be a folder inside the one just made
safe_destdir() {
    case "$work" in /?*/solwind-install-??????) ;; *) die "unexpected temporary folder '$work': nothing done" ;; esac
    case "$1" in "$work"/?*) [ -d "$work" ] ;; *) die "DESTDIR '$1' is not inside $work: nothing done" ;; esac
}
safe_destdir "$work/root"
trap 'rm -rf "$work"' EXIT
trap 'exit 130' INT TERM HUP

mkdir -p "$work/home" "$work/config" || die "can't write in $work"
export HOME="$work/home" XDG_CONFIG_HOME="$work/config"
export SOLWIND_LANG=en LC_ALL=C

failures=0
fail() { echo "FAIL: $*" >&2; failures=$((failures + 1)); }
# same <what> <expected file> <actual file>
same() {
    diff -u "$2" "$3" > "$work/diff" && return 0
    fail "$1"
    sed -n '3,$p' "$work/diff" >&2
}

# run_make <target> <destdir> <prefix>    (umask 077: the modes must come from the Makefile, not from the caller)
run_make() {
    safe_destdir "$2"
    (umask 077; make -C "$src" "$1" DESTDIR="$2" PREFIX="$3") > "$work/make.log" 2>&1 && return 0
    fail "make $1 PREFIX=$3 failed"
    tail -n 20 "$work/make.log" >&2
    return 1
}

# ---------- what must be there ----------

# The folders that are the app's (all of each), and those that are not installed
app_dirs="assets components modules services utils scripts"
other_dirs="bin dist docs tests"
for d in "$src"/*/; do
    d=${d%/}
    d=${d##*/}
    case " $app_dirs $other_dirs " in *" $d "*) ;; *) fail "the folder $d/ is neither installed nor known as left out (app_dirs, other_dirs)" ;; esac
done

# (a file deleted in the working folder is still listed: it is missed in the install)
(cd "$src" && git ls-files -co --exclude-standard -- $app_dirs) | sort -u > "$work/sources"
[ -s "$work/sources" ] || die "git lists no file of the app in $src"

# type (f file, d folder, l link), mode, path; P is the prefix
expected_files() {
    {
        cat <<'END'
f 755 P/bin/solwind-quickshell
f 644 P/share/applications/solwind.desktop
f 644 P/share/icons/hicolor/scalable/apps/solwind.svg
f 644 P/share/licenses/solwind-quickshell/LICENSE
f 644 P/share/solwind-quickshell/shell.qml
f 644 P/share/solwind-quickshell/VERSION
f 644 P/lib/systemd/user/solwind-tray.service
l 777 P/lib/systemd/user/solwind.service.wants/solwind-tray.service
END
        sed -e '/^scripts\/.*\.py$/{s|^|f 755 P/share/solwind-quickshell/|;b' -e '}' -e 's|^|f 644 P/share/solwind-quickshell/|' "$work/sources"
    } | sed "s|P/|${1#/}/|"
}

# The folders of the files above (all 755)
expected_tree() {
    expected_files "$1" > "$work/files"
    {
        cat "$work/files"
        sed 's|^. ... ||' "$work/files" | while IFS= read -r p; do
            while p=$(dirname "$p"); [ "$p" != . ]; do echo "d 755 $p"; done
        done
    } | sort -u
}

tree_of() { find "$1" -mindepth 1 -printf '%y %m %P\n' | sort -u; }
files_of() { find "$1" ! -type d -printf '%y %m %P\n' | sort; }

# What an uninstall may leave: folders that other programs share
shared_folders() {
    p=${1#/}
    for d in "$p/bin" "$p/lib/systemd/user" "$p/share/applications" "$p/share/icons/hicolor/scalable/apps" "$p/share/licenses"; do
        while [ "$d" != . ]; do echo "d 755 $d"; d=$(dirname "$d"); done
    done | sort -u
}

# ---------- the content of what was installed ----------

# line <file> <key> <value>
line() { grep -qxF -- "$2=$3" "$1" 2>/dev/null || fail "${1##*/}: expected '$2=$3', found: $(grep "^$2=" "$1" 2>/dev/null)"; }

check_content() {
    r=$1 p=$2
    desktop=$r$p/share/applications/solwind.desktop
    unit=$r$p/lib/systemd/user/solwind-tray.service
    for f in "$desktop" "$unit"; do
        [ -f "$f" ] || continue     # (the listing has said so)
        ! grep -q '@[A-Z]*@' "$f" || fail "${f#"$r"}: a @...@ placeholder is left"
    done
    ! grep -rqF -- "$r" "$r" || fail "the DESTDIR is written into an installed file: $(grep -rlF -- "$r" "$r" | head -n 1)"

    case "$p" in
        /usr|/usr/local) line "$desktop" Exec solwind-quickshell
                         line "$desktop" Icon solwind ;;
        *)               line "$desktop" Exec "$p/bin/solwind-quickshell"
                         line "$desktop" Icon "$p/share/icons/hicolor/scalable/apps/solwind.svg" ;;
    esac
    line "$unit" ExecStart "$p/bin/solwind-quickshell --background"
    link=$r$p/lib/systemd/user/solwind.service.wants/solwind-tray.service
    [ "$(readlink "$link")" = ../solwind-tray.service ] || fail "the link in solwind.service.wants points to: $(readlink "$link")"

    # the installed command finds its own files (share/solwind-quickshell next to bin)
    got=$(sh "$r$p/bin/solwind-quickshell" --version 2>&1)
    [ "$got" = "solwind-quickshell $(cat "$src/VERSION")" ] || fail "installed 'solwind-quickshell --version' says: $got"
}

# ---------- the runs ----------

for prefix in /usr/local /usr /opt/solwind; do
    echo "== PREFIX=$prefix"
    root=$work/root${prefix##*/}
    run_make install "$root" "$prefix" || continue
    expected_tree "$prefix" > "$work/expected"
    tree_of "$root" > "$work/actual"
    same "PREFIX=$prefix: installed files and modes (- expected, + found)" "$work/expected" "$work/actual"
    check_content "$root" "$prefix"

    run_make uninstall "$root" "$prefix" || continue
    shared_folders "$prefix" > "$work/expected"
    tree_of "$root" > "$work/actual"
    same "PREFIX=$prefix: what is left after uninstall (- expected, + found)" "$work/expected" "$work/actual"
done

# What make must refuse, with nothing written. (The DESTDIR stays inside $work, also if the check were gone.)
echo "== refused"
safe_destdir "$work/refused/root"
if make -C "$src" install DESTDIR="$work/refused/root/" PREFIX=usr > "$work/make.log" 2>&1; then fail "a relative PREFIX was accepted"; fi
[ ! -e "$work/refused" ] || fail "a relative PREFIX: something was written"

prefix=/usr/local
# old <file> <content>
old() { mkdir -p "$(dirname "$1")" && printf '%s\n' "$2" > "$1"; }
# Solwind 1.1.0's own menu entry, icon and tray unit (they run solwind, not solwind-quickshell)
old_files() {
    old "$p/share/applications/solwind.desktop" 'Exec=solwind'
    old "$p/share/icons/hicolor/scalable/apps/solwind.svg" x
    old "$p/lib/systemd/user/solwind-tray.service" "ExecStart=$prefix/bin/solwind --background"
}

echo "== update over an older install"
root=$work/rootupdate
p=$root$prefix
old_files
old "$p/share/solwind-quickshell/gone.qml" x
if run_make install "$root" "$prefix"; then
    expected_files "$prefix" | sort > "$work/expected"
    files_of "$root" > "$work/actual"
    same "update: files after installing over an old install" "$work/expected" "$work/actual"
    check_content "$root" "$prefix"
fi

# Files of others under the same names, and Solwind's own: uninstall leaves them
echo "== other programs' files"
root=$work/rootothers
p=$root$prefix
old_files
old "$p/bin/solwind-quickshell" '#!/bin/sh'
old "$p/bin/solwind" '# Solwind launcher'
old "$p/share/solwind/VERSION" x
files_of "$root" > "$work/expected"
if run_make uninstall "$root" "$prefix"; then
    files_of "$root" > "$work/actual"
    same "uninstall touched files that aren't this app's (- expected, + found)" "$work/expected" "$work/actual"
fi

if [ "$failures" -gt 0 ]; then
    echo "install-test: $failures failure(s)" >&2
    exit 1
fi
echo "install-test: passed"

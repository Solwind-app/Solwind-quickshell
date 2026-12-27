# Solwind-quickshell: Solwind's window (Quickshell) and tray icon. Nothing is built (QML and a Python helper);
# Solwind itself (the background service solwindd, the solwind command and the QML module the window imports) is
# installed from its own repository first: https://github.com/Solwind-app/Solwind
#   sudo make install          installs under /usr/local (somewhere else: PREFIX=...)
#   sudo make uninstall        removes it (Solwind and your settings in ~/.config/solwind stay)
# Updating: git pull, solwind-quickshell quit, sudo make install, then solwind-quickshell.
# Packaging: make DESTDIR=/package/root PREFIX=/usr install   (the checks against the running system are skipped)

PREFIX  ?= /usr/local
DESTDIR ?=
# A trailing slash would end up in the paths written into the menu entry and the unit ("DESTDIR=/" = none)
override PREFIX  := $(patsubst %/,%,$(PREFIX))
override DESTDIR := $(patsubst %/,%,$(DESTDIR))
# The recipes use the paths unquoted, so only plain absolute ones are accepted: a space would make "rm -rf" remove
# another folder. Checked in the shell, through the environment (exactly as given).
export SW_PREFIX  := $(PREFIX)
export SW_DESTDIR := $(DESTDIR)
CHECK_PATHS = case "$$SW_PREFIX" in /?*) ;; *) echo "PREFIX must be an absolute path (got: '$$SW_PREFIX')" >&2; exit 1 ;; esac; \
	case "$$SW_DESTDIR" in ""|/?*) ;; *) echo "DESTDIR must be empty or an absolute path (got: '$$SW_DESTDIR')" >&2; exit 1 ;; esac; \
	case "$$SW_PREFIX$$SW_DESTDIR" in *[!A-Za-z0-9_./+-]*) \
		echo "PREFIX and DESTDIR may only use letters, digits and _ . / + - (no spaces)" >&2; exit 1 ;; esac

APPDIR  = $(DESTDIR)$(PREFIX)/share/solwind-quickshell
BINDIR  = $(DESTDIR)$(PREFIX)/bin
APPSDIR = $(DESTDIR)$(PREFIX)/share/applications
ICONDIR = $(DESTDIR)$(PREFIX)/share/icons/hicolor/scalable/apps
UNITDIR = $(DESTDIR)$(PREFIX)/lib/systemd/user
LICDIR  = $(DESTDIR)$(PREFIX)/share/licenses/solwind-quickshell

# /usr and /usr/local are on every PATH and XDG_DATA_DIRS: the menu entry uses the short command and the theme icon;
# anywhere else full paths
STD          = $(filter /usr /usr/local,$(PREFIX))
DESKTOP_EXEC = $(if $(STD),solwind-quickshell,$(PREFIX)/bin/solwind-quickshell)
DESKTOP_ICON = $(if $(STD),solwind,$(PREFIX)/share/icons/hicolor/scalable/apps/solwind.svg)

# Did the menu folder exist before this install? (read when make starts, before any recipe runs) A launcher that was
# already running doesn't look at a folder that appeared after it started (Quickshell's, which Caelestia uses)
APPS_NEW := $(if $(wildcard $(APPSDIR)),,1)

# Files the window app needs at runtime
APP_FILES = shell.qml VERSION
APP_DIRS  = components modules services utils scripts assets

# The menu entry and the tray icon's unit are this app's only when they run solwind-quickshell (Solwind 1.1.0 and
# older installed files of the same names that ran solwind; those are replaced by install and left by uninstall)
OURS_DESKTOP = grep -q '^Exec=\(.*/\)\?solwind-quickshell$$' $(APPSDIR)/solwind.desktop 2>/dev/null
OURS_TRAY    = grep -q '^ExecStart=.*/solwind-quickshell --background$$' $(UNITDIR)/solwind-tray.service 2>/dev/null

.PHONY: all help install uninstall

all help:
	@echo "Solwind-quickshell $$(cat VERSION): nothing to build"
	@echo "  sudo make install          install under $(PREFIX)"
	@echo "  sudo make uninstall        remove it (Solwind and your settings stay)"

install:
	@$(CHECK_PATHS)
	@[ -n "$(DESTDIR)" ] || sh dist/install-check.sh install "$(PREFIX)"
	@# the new copy is built next to the old one and swapped in only when complete
	rm -rf $(APPDIR).new $(APPDIR).old
	install -d $(APPDIR).new
	cp -r --no-preserve=ownership,mode $(APP_FILES) $(APP_DIRS) $(APPDIR).new/
	find $(APPDIR).new -type d -exec chmod 755 {} +
	find $(APPDIR).new -type f -exec chmod 644 {} +
	chmod 755 $(APPDIR).new/scripts/*.py
	if [ -e $(APPDIR) ]; then mv $(APPDIR) $(APPDIR).old; fi
	mv $(APPDIR).new $(APPDIR)
	rm -rf $(APPDIR).old
	install -Dm 755 bin/solwind-quickshell $(BINDIR)/solwind-quickshell
	install -d $(APPSDIR)
	sed -e 's|@BINDIR@/solwind-quickshell|$(DESKTOP_EXEC)|g' -e 's|^Icon=solwind$$|Icon=$(DESKTOP_ICON)|' dist/solwind.desktop > $(APPSDIR)/solwind.desktop
	chmod 644 $(APPSDIR)/solwind.desktop
	install -Dm 644 assets/solwind.svg $(ICONDIR)/solwind.svg
	@# the tray icon starts with Solwind's service (whoever starts it: login, solwind start); it ends by itself when
	@# the tray is off and the keyboard light doesn't follow the theme
	install -d $(UNITDIR)
	sed 's|@BINDIR@|$(PREFIX)/bin|g' dist/solwind-tray.service > $(UNITDIR)/solwind-tray.service
	chmod 644 $(UNITDIR)/solwind-tray.service
	install -d $(UNITDIR)/solwind.service.wants
	ln -sfn ../solwind-tray.service $(UNITDIR)/solwind.service.wants/solwind-tray.service
	install -Dm 644 LICENSE $(LICDIR)/LICENSE
	@[ -n "$(DESTDIR)" ] || sh dist/install-check.sh installed "$(PREFIX)" "$(APPS_NEW)"

uninstall:
	@$(CHECK_PATHS)
	@[ -n "$(DESTDIR)" ] || sh dist/install-check.sh uninstall "$(PREFIX)"
	rm -rf $(APPDIR) $(APPDIR).new $(APPDIR).old $(LICDIR)
	@# the command only if it is this app's launcher (a 'solwind-quickshell' of another program stays)
	if [ -f $(BINDIR)/solwind-quickshell ] && head -n 2 $(BINDIR)/solwind-quickshell | grep -q '^# Solwind-quickshell launcher'; then rm -f $(BINDIR)/solwind-quickshell; fi
	if $(OURS_DESKTOP); then rm -f $(APPSDIR)/solwind.desktop $(ICONDIR)/solwind.svg; fi
	if $(OURS_TRAY); then rm -f $(UNITDIR)/solwind-tray.service $(UNITDIR)/solwind.service.wants/solwind-tray.service; fi
	rmdir $(UNITDIR)/solwind.service.wants 2>/dev/null || true
	@[ -n "$(DESTDIR)" ] || sh dist/install-check.sh removed "$(PREFIX)"

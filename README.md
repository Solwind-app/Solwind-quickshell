# Solwind-quickshell

**The window and tray icon for [Solwind](https://github.com/Solwind-app/Solwind)**, made with [Quickshell](https://quickshell.org) for [Caelestia dots](https://github.com/caelestia-dots).

Solwind is a background service (solwindd) that drives a laptop's fans and keyboard light. This window is only a client of its D-Bus API: it shows what solwindd does and sends it what you change. Fan control and its safety stay in solwindd, so closing or crashing the window changes nothing for the fans.

| Fan control | Keyboard | Plugins |
|---|---|---|
| ![Fan control](docs/screenshots/fan.png) | ![Keyboard lighting](docs/screenshots/keyboard.png) | ![Plugins](docs/screenshots/plugins.png) |

> [!WARNING]
> Solwind drives your fans. Read the warning in [Solwind's README](https://github.com/Solwind-app/Solwind#readme) before you use it.

> [!NOTE]
> I used AI assistance while building this project. I reviewed parts of the code myself and tested the features my own laptops have before publishing it.

## Install

Install [Solwind](https://github.com/Solwind-app/Solwind#install) first: this window needs its `solwind` command, solwindd and its QML module (`import Solwind`, installed next to solwindd).

| Needed | For | Arch package |
|---|---|---|
| Solwind 1.3.0 or newer (D-Bus API 4); 1.4.0 for the plugin suggestions, 1.5.0 for a color per zone | everything | [Solwind](https://github.com/Solwind-app/Solwind) |
| [Quickshell](https://quickshell.org) 0.3.x, [Caelestia shell](https://github.com/caelestia-dots/shell), Material Symbols | the window | `quickshell`, `caelestia-shell` (AUR), `ttf-material-symbols-variable` |
| Optional | tray icon | `python-gobject` |

```sh
git clone https://github.com/Solwind-app/Solwind-quickshell.git
cd Solwind-quickshell
sudo make install
solwind-quickshell                # open the window (starts Solwind's service if it isn't running)
```

Nothing is built. It installs under `/usr/local` (`PREFIX=...` for somewhere else): the app in `share/solwind-quickshell`, the `solwind-quickshell` command, the menu entry, the icon and `solwind-tray.service`, which starts the tray icon with Solwind's service.

## Usage

```sh
solwind-quickshell                # open the window
solwind-quickshell toggle         # show or hide it (hide too)
solwind-quickshell quit           # quit the window and Solwind's service (the fans go back to automatic)
solwind-quickshell report         # the window's details; to share them use solwind report, which includes them
```

Closing the window doesn't stop Solwind: it keeps controlling the fans. A small part of the app stays in the background for the tray icon, or, with the tray icon off, while the keyboard light follows Caelestia's theme: it tells Solwind the new colors. Everything else (profiles, max fan, the keyboard, plugins, reports) is Solwind's `solwind` command: `solwind help`. The window class is `solwind`.

## Update and uninstall

```sh
git pull
solwind-quickshell quit
sudo make install
solwind-quickshell
```

**Uninstall:** `solwind-quickshell quit`, then `sudo make uninstall`. Solwind and your settings stay.

**Packaging:** `make DESTDIR=/package/root PREFIX=/usr install`.

## Running from the cloned folder

With Solwind installed (or a built Solwind checkout whose `bin/solwind` is on `PATH`), run `./bin/solwind-quickshell`; quit the installed copy first. `SOLWIND_CLI` and `SOLWIND_LIB` choose another Solwind: its `solwind` command, and the folder with solwindd and `qml/`.

The code is laid out like this:

- `shell.qml`: the window, the tray and the `solwind-quickshell` commands (`qs ipc`).
- `services/Scheme.qml`: Caelestia's colors, for the window and for the keyboard light (given to solwindd, which knows no desktop).
- `services/`: Solwind's state for the pages, straight from its QML module (`import Solwind`), and the changes sent to it. No rule of Solwind is repeated here: if a page needs to know something solwindd doesn't say, solwindd has to say it. Turkish texts are in `services/translations.js`.
- `modules/`, `components/`: the pages and their parts.
- `scripts/tray.py`: the tray icon (Quickshell can show tray icons but can't publish one).

## Reporting a problem

Use **Create report** in Settings (or `solwind report`) and attach the file to a [Solwind issue](https://github.com/Solwind-app/Solwind/issues).

## License

Copyright (C) 2026 Kerim Özgür Tükenmez

Solwind-quickshell is free software under the **GNU General Public License version 3**, without any warranty; see [`LICENSE`](LICENSE).

The transparency math in `services/Colours.qml` is adapted from [Caelestia shell](https://github.com/caelestia-dots/shell) (GPL-3.0), whose QML plugin this window uses at runtime (not included). The layout follows Caelestia's settings app. Quickshell (LGPL-3.0), Qt (LGPL-3.0) and Material Symbols (Apache-2.0) are separate and not included.

Thanks to [Caelestia](https://github.com/caelestia-dots), [Quickshell](https://quickshell.org), [Qt](https://www.qt.io) and [Material Symbols](https://fonts.google.com/icons).

Solwind-quickshell is an independent project, not made or supported by the developers of any project named here, or by any laptop maker.

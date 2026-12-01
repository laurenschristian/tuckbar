<p align="center">
  <img src="icon.png" width="128" height="128" alt="TuckBar icon">
</p>

<h1 align="center">TuckBar</h1>

<p align="center">
  A lightweight, native menu bar organizer for macOS.
</p>

<p align="center">
  <a href="https://github.com/laurenschristian/tuckbar/releases/latest"><img src="https://img.shields.io/github/v/release/laurenschristian/tuckbar" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/macOS-13%2B-blue" alt="macOS 13+">
  <img src="https://img.shields.io/badge/arch-Apple%20Silicon%20%7C%20Intel-lightgrey" alt="Universal binary">
  <a href="LICENSE"><img src="https://img.shields.io/github/license/laurenschristian/tuckbar" alt="MIT License"></a>
</p>

## Overview

TuckBar hides menu bar icons you do not need to see all the time. Click one control to show or hide them.

TuckBar is built for low, stable resource use. It is a single AppKit source file with no dependencies, timers, polling, or network access. It draws its icons once at launch. After that, it does no work until you click it.

## Performance

Measured on macOS 26, Apple Silicon:

| Metric | TuckBar 1.1.0 |
| --- | --- |
| Memory footprint | 25 MB, stable over time |
| Idle CPU | 0% |
| App bundle size | 420 KB |
| Download size | 252 KB |

## Features

- Show or hide menu bar icons with one click
- Customizable global hotkey (default ⌃⌥⌘T), plus Shift to show everything
- Optional always-hidden section for icons you almost never need
- Optional auto-hide 10 seconds after you expand
- Launch at login
- Positions persist across restarts
- Universal binary for Apple Silicon and Intel
- No analytics, no network access, no settings window

## Requirements

- macOS 13 Ventura or later

## Installation

### Homebrew (recommended)

```sh
brew install --cask laurenschristian/tap/tuckbar
xattr -dr com.apple.quarantine /Applications/TuckBar.app
```

### Manual download

1. Download the latest `TuckBar-vX.Y.Z.dmg` from [Releases](https://github.com/laurenschristian/tuckbar/releases/latest).
2. Open the disk image and drag TuckBar to Applications.
3. Run `xattr -dr com.apple.quarantine /Applications/TuckBar.app`.

> [!NOTE]
> TuckBar is not notarized by Apple yet, so Gatekeeper blocks the first launch. The `xattr` command removes the download quarantine flag. You can also approve the app in System Settings > Privacy & Security > Open Anyway.

## Usage

1. Launch TuckBar. A chevron and a `|` separator appear in the menu bar.
2. Hold Cmd and drag the icons you want to hide to the left of the separator.
3. Click the chevron, or press ⌃⌥⌘T, to show or hide those icons.
4. Right-click or Control-click the chevron to open the menu.

| Action | Result |
| --- | --- |
| Click the chevron, or ⌃⌥⌘T | Show or hide the hidden section |
| Option-click the chevron, or ⌃⌥⌘⇧T | Show everything, including the always-hidden section |
| Right-click or Control-click the chevron | Open the menu |

| Menu item | Description |
| --- | --- |
| Auto-hide after 10s | Hides the icons again 10 seconds after you expand them |
| Always-hidden section | Adds a second `‖` separator. Icons to its left stay hidden until you show everything |
| Hotkey Enabled | Turns the global hotkeys on or off |
| Set Hotkey… | Records a new shortcut. Show All uses the same shortcut plus Shift |
| Launch at Login | Starts TuckBar when you log in |
| Quit TuckBar | Quits the app |

### Always-hidden section

Turn on Always-hidden section in the menu. A `‖` separator appears to the left of the `|` separator. Hold Cmd and drag the icons you rarely need to the left of `‖`. A normal click does not show these icons. Option-click the chevron or press ⌃⌥⌘⇧T to show them. When you show everything, TuckBar hides it again after 10 seconds.

The order from left to right must be `‖`, then `|`, then the chevron. If a separator is out of order, TuckBar does not collapse it, so it cannot hide its own controls.

### macOS 27

macOS 27 broke the separator trick that TuckBar, Hidden Bar, Ice and Bartender used. On macOS 27, TuckBar hides whole apps by flipping their switches under System Settings > Menu Bar > Allow in the Menu Bar:

1. The first time TuckBar hides icons, it opens a file panel. Select `group.com.apple.controlcenter.plist` and click Allow. macOS does not let TuckBar change those switches without this one-time step.
2. Right-click the chevron and open **Apps to Hide**. Tick the apps whose icons you want hidden.
3. Click the chevron, or press ⌃⌥⌘T, to show or hide them.

To keep the bar almost empty, turn on **Show Only Ticked Apps**. The list becomes **Apps to Show**: every other app is hidden when TuckBar is closed. Apple's own items (Wi-Fi, battery, Spotlight, Control Center, Focus, clock) always stay, and clicking the clock still opens Notification Center.

TuckBar only turns back on the switches it turned off. Quitting TuckBar shows everything again. There is no separator on macOS 27, and the position of icons does not matter. Apple's `»` overflow button holds icons that do not fit next to the notch.

TuckBar also responds to `tuckbar://toggle`, `tuckbar://collapse` and `tuckbar://expand`.

## How it works

TuckBar adds a chevron and one or two separators to the menu bar. To hide icons, it expands a separator to 10,000 points wide. This pushes every item to its left off screen. To show them, it returns the separator to its normal width. The hotkeys use the Carbon hotkey API, so TuckBar needs no Accessibility permission. macOS stores each item's position, so the layout persists across restarts.

## Building from source

Building requires the Xcode Command Line Tools (`xcode-select --install`).

```sh
git clone https://github.com/laurenschristian/tuckbar.git
cd tuckbar
./build.sh install
```

| Command | Result |
| --- | --- |
| `./build.sh` | Builds `build/TuckBar.app` (universal) |
| `./build.sh install` | Builds, installs to `/Applications`, and launches |
| `./build.sh release` | Builds `build/TuckBar-v<version>.dmg` and prints its SHA-256 |
| `swift scripts/make-icon.swift` | Regenerates `icon.png` and `Resources/AppIcon.icns` |

The version is set in `Info.plist`.

## Uninstalling

```sh
brew uninstall --zap --cask tuckbar
```

For a manual install, quit TuckBar, delete `/Applications/TuckBar.app`, and run `defaults delete com.laurenschristian.tuckbar`.

## License

TuckBar is released under the [MIT License](LICENSE).

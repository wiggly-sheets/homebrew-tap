# sketchybar

sketchybar ships as a formula in the `wiggly-sheets/homebrew-tap` tap, the one tap that holds every wiggly-sheets product.

## Install

```bash
brew tap wiggly-sheets/homebrew-tap
brew trust wiggly-sheets/homebrew-tap
brew install wiggly-sheets/homebrew-tap/sketchybar
```

The formula is named `sketchybar`, the same name the `felixkratz/formulae` tap uses. Homebrew keeps one install per name, so remove the upstream formula first if you have it:

```bash
brew uninstall --formula sketchybar
```

Always use the fully qualified name for install and upgrade. A bare `brew install sketchybar` resolves to whichever tap Homebrew prefers, which is often the upstream one.

## What is sketchybar?

A status bar for macOS that replaces the system menu bar with one you define in a shell script. This build is the wiggly-sheets fork of SketchyBar. It tracks upstream and adds ring items, item badges, SF Symbols, image rotation, typographical width, popup grids, better menu bar item handling, and lower CPU use.

## Requirements

- macOS 11 or later
- Apple Silicon (arm64) and Intel (x86_64) builds
- Variable SF Symbol rendering needs macOS 13 or later

## How the tap stays current

The tap renders this formula from its own template, `automation/templates/sketchybar.rb.tmpl`, and follows the latest stable release of the upstream repository. A new upstream release reaches the tap without any manual step.

The rules for the tap live in `AGENTS.md`. The mechanics of the generator live in `automation/README.md`.

## Updating

When a new version is released, upgrade the tool:

```bash
brew upgrade wiggly-sheets/homebrew-tap/sketchybar
```

Restart the bar to pick up the new build. Kill the running process and start it again, or reload it:

```bash
sketchybar --reload
```

## Uninstalling

```bash
brew uninstall sketchybar
```

## Project

- Project repository: https://github.com/wiggly-sheets/SketchyBar
- Releases: https://github.com/wiggly-sheets/SketchyBar/releases

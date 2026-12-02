# sketchybar-fork

sketchybar-fork ships as a formula in the `wiggly-sheets/homebrew-tap` tap, the one tap that holds every wiggly-sheets product.

## Install

```bash
brew tap wiggly-sheets/homebrew-tap
brew trust wiggly-sheets/homebrew-tap
brew install sketchybar-fork
```

The formula installs the binary as `sketchybar`. The upstream formula owns that name, so this formula is called `sketchybar-fork` and declares a conflict. If the upstream formula is installed and linked, Homebrew stops and asks you to remove it first:

```bash
brew uninstall --formula sketchybar
```

## What is sketchybar-fork?

A status bar for macOS that replaces the system menu bar with one you define in a shell script. This build is the wiggly-sheets fork of SketchyBar. It tracks upstream and adds ring items, item badges, SF Symbols, image rotation, typographical width, popup grids, better menu bar item handling, and lower CPU use.

## Requirements

- macOS 11 or later
- Apple Silicon (arm64) and Intel (x86_64) builds
- Variable SF Symbol rendering needs macOS 13 or later

## How the tap stays current

The tap renders this formula from its own template, `automation/templates/sketchybar-fork.rb.tmpl`, and follows the latest stable release of the upstream repository. A new upstream release reaches the tap without any manual step.

The rules for the tap live in `AGENTS.md`. The mechanics of the generator live in `automation/README.md`.

## Updating

When a new version is released, upgrade the tool:

```bash
brew upgrade sketchybar-fork
```

Restart the bar to pick up the new build. Kill the running process and start it again, or reload it:

```bash
sketchybar --reload
```

## Uninstalling

```bash
brew uninstall sketchybar-fork
```

## Project

- Project repository: https://github.com/wiggly-sheets/SketchyBar
- Releases: https://github.com/wiggly-sheets/SketchyBar/releases

# borders

borders ships as a formula in the `wiggly-sheets/homebrew-tap` tap, the one tap that holds every wiggly-sheets product.

## Install

```bash
brew tap wiggly-sheets/homebrew-tap
brew trust wiggly-sheets/homebrew-tap
brew install borders
```

## What is borders?

A window border system for macOS. borders draws colored outlines around focused and unfocused windows by talking to the window server directly, so it needs no accessibility permission and does not slow down window movement. This build is the wiggly-sheets fork of JankyBorders and adds double borders, gradients, focus animations, blurred backgrounds, shimmer, yabai state colors, and inside-window borders.

## Requirements

- macOS 14 or later
- Apple Silicon (arm64) and Intel (x86_64), shipped as one universal binary
- Optional: yabai or AeroSpace to start borders with your window manager

## How the tap stays current

The tap renders this formula from its own template, `automation/templates/borders.rb.tmpl`, and follows the latest stable release of the upstream repository. A new upstream release reaches the tap without any manual step.

The rules for the tap live in `AGENTS.md`. The mechanics of the generator live in `automation/README.md`.

## Updating

When a new version is released, upgrade the tool:

```bash
brew upgrade borders
```

Restart the running borders process to pick up the new build.

## Uninstalling

```bash
brew uninstall borders
```

## Project

- Project repository: https://github.com/wiggly-sheets/JankyBorders
- Releases: https://github.com/wiggly-sheets/JankyBorders/releases

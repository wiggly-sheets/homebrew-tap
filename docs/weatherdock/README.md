# weatherdock

weatherdock ships as a cask in the `wiggly-sheets/homebrew-tap` tap, the one tap that holds every wiggly-sheets product.

## Install

```bash
brew tap wiggly-sheets/homebrew-tap
brew trust wiggly-sheets/homebrew-tap
brew install --cask weatherdock
```

## What is weatherdock?

A fork of WeatherDock for macOS 26 and later. Current weather, Swift Charts graphs, an animated RainViewer radar with zoom presets and an optional satellite layer, a 7-day forecast with a full day view, and air quality from Open-Meteo CAMS — all in the menu bar popover, with no account and no API key.

## Requirements

- macOS 26 or later

## How the tap stays current

The tap renders this cask from its own template, `automation/templates/weatherdock.rb`, and follows the latest stable release of the upstream repository. A new upstream release reaches the tap without any manual step.

The rules for the tap live in `AGENTS.md`. The mechanics of the generator live in `automation/README.md`.

## Updating

```bash
brew upgrade --cask weatherdock
```

## Uninstalling

```bash
brew uninstall --cask weatherdock
brew untap wiggly-sheets/homebrew-tap
```

## Project

- App repository: https://github.com/wiggly-sheets/WeatherDock
- Releases: https://github.com/wiggly-sheets/WeatherDock/releases

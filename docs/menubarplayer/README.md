# menubarplayer

menubarplayer ships as a cask in the `wiggly-sheets/homebrew-tap` tap, the one tap that holds every wiggly-sheets product.

## Install

```bash
brew tap wiggly-sheets/homebrew-tap
brew trust wiggly-sheets/homebrew-tap
brew install --cask menubarplayer
```

## What is menubarplayer?

MenuBarPlayer is a native macOS menu bar player. It shows the current track from Spotify, Apple Music or any MPD server in the menu bar. The item combines cover art, a track title (four layouts, with optional scrolling for long titles), transport controls and a live audio visualizer in any mix. Clicking the item opens a popover with artwork, a spectrum visualizer and a seek bar.

The spectrum comes from a CoreAudio process tap of the system output mix. When the tap is unavailable, an animated waveform takes its place. A playback coordinator merges every source into one active session, so transport always talks to the player that is actually playing.

Apple gated direct MediaRemote reads in macOS 15.4. The Now Playing source works around that gate with a bundled BSD 3-Clause helper (ungive/mediaremote-adapter, vendored in the app repository and running under `/usr/bin/perl`), so every app that publishes to the system Now Playing session works: Plexamp, IINA, VLC, QuickTime, browsers and Apple Music. Verified live on macOS 27.2.1.

## Requirements

- macOS 26 (Tahoe) or later
- Automation permission for Spotify and Apple Music, granted on first control

## How the tap stays current

The tap renders this cask from its own template, `automation/templates/menubarplayer.rb`, and follows the latest stable release of the upstream repository. A new upstream release reaches the tap without any manual step.

The rules for the tap live in `AGENTS.md`. The mechanics of the generator live in `automation/README.md`.

## Updating

```bash
brew upgrade --cask menubarplayer
```

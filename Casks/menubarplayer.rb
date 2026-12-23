# Generated from automation/templates/menubarplayer.rb. Edit the template, not this file.
cask "menubarplayer" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "2.2.2"
  sha256 arm:   "6460092991e7854258a6618381f744fe07e75956342e4fb55fedd36461f65f88",
         intel: "f00bda545a41b26927dcaf08a3c1932b1100f31440b63076f142e74806ff562e"

  url "https://github.com/wiggly-sheets/MenuBarPlayer/releases/download/v#{version}/MenuBarPlayer-#{version}-#{arch}.dmg"
  name "MenuBarPlayer"
  desc "Playback controls for Spotify, Music, MPD and Now Playing apps"
  homepage "https://github.com/wiggly-sheets/MenuBarPlayer"

  depends_on macos: :tahoe

  app "MenuBarPlayer.app"

  zap trash: "~/Library/Preferences/com.zm.menubarplayer.plist"

  caveats <<~EOS
    MenuBarPlayer is ad-hoc signed and not notarized. macOS may block the first launch. If that happens, open it through System Settings > Privacy & Security, right-click the app and choose Open, or remove the quarantine attribute manually:

      xattr -dr com.apple.quarantine "#{appdir}/MenuBarPlayer.app"

    Only run the quarantine command for apps you downloaded from a source you trust.

    On first launch, approve the automation permission prompt so MenuBarPlayer can read and control Spotify and Apple Music.
  EOS
end

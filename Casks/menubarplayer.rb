# Generated from automation/templates/menubarplayer.rb. Edit the template, not this file.
cask "menubarplayer" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.0.0"
  sha256 arm:   "9eddc4685957345aea3e313f157d69d289bf3de97632467cc67f0c0849d7a92d",
         intel: "b5fca8b9136dac06c274101255f91ad35a83fa41fe1451158b12530402b174d5"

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

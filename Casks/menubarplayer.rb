# Generated from automation/templates/menubarplayer.rb. Edit the template, not this file.
cask "menubarplayer" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "2.2.1"
  sha256 arm:   "afbc55abed18cdecd821979824cef028cbbc62e8d5f64aa93cfb56776297534e",
         intel: "bb3489e9893d7406c48dfe49c087364ff97a6c256f9ebecd918727dab177447b"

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

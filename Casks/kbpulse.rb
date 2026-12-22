# Generated from automation/templates/kbpulse.rb. Edit the template, not this file.
cask "kbpulse" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.1.0"
  sha256 arm:   "8090c34ee728a5cec995d00e14f2f49c52133fc33b39ad2ac6560e131618900f",
         intel: "f0983de672f01a0128ce4ab238325af9ea35d4003aa882e4c51667172a969d92"

  url "https://github.com/wiggly-sheets/KBPulse/releases/download/v#{version}/KBPulse-#{version}-#{arch}.dmg"
  name "KBPulse"
  desc "Pulse the keyboard backlight"
  homepage "https://github.com/wiggly-sheets/KBPulse"

  depends_on macos: :sonoma

  app "KBPulse.app"

  zap trash: [
    "~/Library/Application Support/KBPulse",
    "~/Library/Preferences/com.ethanrdoesmc.kbpulseapp.plist",
  ]

  caveats <<~EOS
    KBPulse is ad-hoc signed and not notarized. macOS may block the first launch. If that happens, Control-click the app in Finder and choose Open, or remove the quarantine attribute manually:

      xattr -dr com.apple.quarantine "#{appdir}/KBPulse.app"

    Only run the quarantine command for apps you downloaded from a source you trust.
  EOS
end

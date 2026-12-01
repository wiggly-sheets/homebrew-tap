# Generated from automation/templates/kbpulse.rb. Edit the template, not this file.
cask "kbpulse" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.0.0"
  sha256 arm:   "f7cba96a396d3bc8322a490924755a5032b20ee5ebbe17572a3c11ebc3fa456a",
         intel: "e5972bce1e1036fbda792995915180d731a250f5c5bbe8c634320b5b9a81ac4d"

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

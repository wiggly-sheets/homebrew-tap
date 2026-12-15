# Generated from automation/templates/curtaincall.rb. Edit the template, not this file.
cask "curtaincall" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.0.1"
  sha256 arm:   "0302fedf6eda40e22f2fb4e5e782b7e2fa799fb3b0bde3ae51d5b7912a00579c",
         intel: "c0d28cdc2e67ee56e0b968228ec87b0bbe4a5aa56c996db6e51c8e4ac1c069c1"

  url "https://github.com/wiggly-sheets/CurtainCall/releases/download/v#{version}/CurtainCall-#{version}-#{arch}.dmg"
  name "CurtainCall"
  desc "Cinematic animations for closing, minimizing, and moving windows"
  homepage "https://github.com/wiggly-sheets/CurtainCall"

  depends_on macos: :tahoe

  app "CurtainCall.app"

  zap trash: [
    "~/Library/Application Support/CurtainCall",
    "~/Library/Preferences/dev.zeb.curtaincall.plist",
  ]

  caveats <<~EOS
    CurtainCall is ad-hoc signed and not notarized. macOS may block the first launch. If that happens, open it through System Settings > Privacy & Security, right-click the app and choose Open, or remove the quarantine attribute manually:

      xattr -dr com.apple.quarantine /Applications/CurtainCall.app

    Only run the quarantine command for apps you downloaded from a source you trust.

    CurtainCall needs Accessibility, Screen Recording, and Input Monitoring permissions (System Settings > Privacy & Security). After installing from Homebrew, macOS may need those permissions granted again because the app path changed.
  EOS
end

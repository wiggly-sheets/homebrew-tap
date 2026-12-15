# Generated from automation/templates/curtaincall.rb. Edit the template, not this file.
cask "curtaincall" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.0"
  sha256 arm:   "274840913467318e7e93dafbe92f3d1b5dc51e8166f401b1e5c05a270bb6b727",
         intel: "da44da3ef9472bdd0c6531d244d629913ea5caf7c5363f3d886fe9b57c830697"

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

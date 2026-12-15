# Generated from automation/templates/curtaincall.rb. Edit the template, not this file.
cask "curtaincall" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.1.0"
  sha256 arm:   "e74e5f55ca3d54ac12524b16f5530d058d5ceb15b6b13d26e4a60ab7d9d4e235",
         intel: "5573a3327139e6d64d6c6a25823185a8440d6c72a25f154846d25aaef1b62fdf"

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

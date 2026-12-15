# Generated from automation/templates/curtaincall.rb. Edit the template, not this file.
cask "curtaincall" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.0.2"
  sha256 arm:   "1f6cd131838b0647a45fe16142d626686b13055b4d547b42be3986cf8d86b31e",
         intel: "d16b097eec1c603157d52d9c8e6a4575dbd9ff2bd4ab914ba49bf9e2bd6d87b8"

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

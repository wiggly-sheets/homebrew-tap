# Generated from automation/templates/sketchybar-studio.rb. Edit the template, not this file.
cask "sketchybar-studio" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.2.0"
  sha256 arm:   "e6461636094ac9be08ce2808d1f50a378520749edcafbee9454b62fadfbef9a0",
         intel: "d794025fb44a01a753102706ba015fc1559f830edd44a3b1cfe2d8f8de92f5a0"

  url "https://github.com/wiggly-sheets/SketchyBar-Studio/releases/download/v#{version}/SketchyBarStudio-#{version}-#{arch}.dmg"
  name "SketchyBar Studio"
  desc "Preview and edit SketchyBar configs in real time"
  homepage "https://github.com/wiggly-sheets/SketchyBar-Studio"

  depends_on macos: :sonoma

  app "SketchyBarStudio.app"

  zap trash: [
    "~/Library/Application Support/SketchyBarStudio",
    "~/Library/Preferences/app.codex.SketchyBarStudio.plist",
  ]

  caveats <<~EOS
    SketchyBar Studio preview builds are unsigned and not notarized. If macOS blocks the app after install, open it through System Settings > Privacy & Security, right-click the app and choose Open, or remove the quarantine attribute manually:

      xattr -dr com.apple.quarantine "#{appdir}/SketchyBarStudio.app"

    Only run the quarantine command for apps you downloaded from a source you trust.
  EOS
end

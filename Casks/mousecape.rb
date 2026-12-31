# Generated from automation/templates/mousecape.rb. Edit the template, not this file.
cask "mousecape" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.3.1"
  sha256 arm:   "77a12e98412a21fdacd01fabacacc6dbe546cb10c65054ba015c193d0b39eb0e",
         intel: "65abf20b6299f1f157fcb64279f4f4c3775e7509c288bf9755445cc5899731ef"

  url "https://github.com/wiggly-sheets/Mousecape-swiftUI/releases/download/v#{version}/Mousecape-#{version}-#{arch}.dmg"
  name "Mousecape"
  desc "Customize system cursors with themes, imports and a built-in editor"
  homepage "https://github.com/wiggly-sheets/Mousecape-swiftUI"

  depends_on macos: :sonoma

  app "Mousecape.app"

  zap trash: [
    "~/Library/Application Support/Mousecape",
    "~/Library/Preferences/com.sdmj76.Mousecape.plist",
  ]

  caveats <<~EOS
    Mousecape is ad-hoc signed and not notarized. macOS may block the first launch. If that happens, Control-click the app in Finder and choose Open, or remove the quarantine attribute manually:

      xattr -dr com.apple.quarantine "#{appdir}/Mousecape.app"

    Only run the quarantine command for apps you downloaded from a source you trust.
  EOS
end

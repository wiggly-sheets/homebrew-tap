# Generated from automation/templates/mousecape.rb. Edit the template, not this file.
cask "mousecape" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.2.0"
  sha256 arm:   "b92b8b17a3afe49a328f0120e227a64a83a70f02e2ea68fd885f4e300bbc8508",
         intel: "86ea6fbb04059dc9720f834d34b47176785cb4ca6e4c551d5324d4ffa074998a"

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

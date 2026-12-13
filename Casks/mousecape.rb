# Generated from automation/templates/mousecape.rb. Edit the template, not this file.
cask "mousecape" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.2.1"
  sha256 arm:   "b51c051e9be25ee9407059a8ce526fa61425faabd34af65b0595bea01a0dc4f5",
         intel: "0c00b5225b4655708566a7edb3d9f09a96f2f1852d6c05d7ded53aceef017504"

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

# Generated from automation/templates/mousecape.rb. Edit the template, not this file.
cask "mousecape" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.3.0"
  sha256 arm:   "9a12b4fdbc93e7ae5280a64368e1f8a8d5ef2ef1b1e1e37ee7715f3e4118474f",
         intel: "6a9544c62a6686eb367a64547c25cc3ac7f1ce44f682b2dbf8c7762385270a00"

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

# Generated from automation/templates/menutitle.rb. Edit the template, not this file.
cask "menutitle" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.1.11"
  sha256 arm:   "a2277c45344545103e5667b68f3b740591a2d48f756e8a0695444f8bcf83bc38",
         intel: "6c9c7ea76d670eb526b14a25d241935b6ea9c2b4a8dbe7f775d3e2aa32cce2e1"

  url "https://github.com/wiggly-sheets/menutitle/releases/download/v#{version}/MenuTitle-#{version}-#{arch}.dmg"
  name "MenuTitle"
  desc "Show the focused window title in the menu bar"
  homepage "https://github.com/wiggly-sheets/menutitle"

  depends_on macos: :sonoma

  app "MenuTitle.app"

  zap trash: "~/Library/Preferences/com.wigglysheets.menutitle.plist"

  caveats <<~EOS
    MenuTitle uses Accessibility access to read window titles and measure the menu bar. Grant it in System Settings > Privacy & Security > Accessibility.

    MenuTitle is ad-hoc signed and not notarized. macOS may block the first launch or ask for Accessibility again after an update. If macOS blocks the app, open it through System Settings > Privacy & Security or remove the quarantine attribute manually:

      xattr -dr com.apple.quarantine "#{appdir}/MenuTitle.app"

    Only run the quarantine command for apps you downloaded from a source you trust.
  EOS
end

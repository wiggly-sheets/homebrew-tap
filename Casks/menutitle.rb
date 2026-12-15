# Generated from automation/templates/menutitle.rb. Edit the template, not this file.
cask "menutitle" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.1.9"
  sha256 arm:   "2c3be52288d42818175786f6dd454110d5cb15837c7aef81d944947e918f8b11",
         intel: "ce849e155b545448e3229f89f7c279b368088565737452fd52b69949e0cf354e"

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

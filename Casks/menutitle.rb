# Generated from automation/templates/menutitle.rb. Edit the template, not this file.
cask "menutitle" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.1.8"
  sha256 arm:   "236d01efa068c75ca81d36653464262527ed13f4abda62f6195a636d0d1ea1aa",
         intel: "56d1e7e39a00a0b68932ff8af798d82dc7dad0581c8ff210b137fc6dac5d219f"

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

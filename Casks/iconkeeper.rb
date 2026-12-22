# Generated from automation/templates/iconkeeper.rb. Edit the template, not this file.
# Homebrew cask for Iconkeeper
#
# Install from the consolidated tap:
#   brew tap wiggly-sheets/homebrew-tap
#   brew install --cask iconkeeper
#
# Or without tapping first:
#   brew install --cask wiggly-sheets/homebrew-tap/iconkeeper

cask "iconkeeper" do
  version "0.2.0"
  sha256 "c6e3ea02a92c504e986e846aeca57ebf164dad242fd8ebb5fc4612dc4003c5de"

  url "https://github.com/wiggly-sheets/Iconkeeper/releases/download/v#{version}/Iconkeeper-#{version}.zip"
  name "Iconkeeper"
  desc "Custom app icons that survive updates"
  homepage "https://github.com/wiggly-sheets/Iconkeeper"

  depends_on arch: :arm64
  depends_on macos: :tahoe

  app "Iconkeeper.app"

  zap trash: [
    "~/Library/Application Support/com.zeb.iconkeeper",
    "~/Library/Preferences/com.zeb.iconkeeper.plist",
  ]

  caveats <<~EOS
    Iconkeeper is signed with an Apple Development certificate and is not notarized. macOS may block the first launch. If that happens, open it through System Settings > Privacy & Security, right-click the app and choose Open, or remove the quarantine attribute manually:

      xattr -dr com.apple.quarantine /Applications/Iconkeeper.app

    Only run that command for apps you downloaded from a source you trust.

    Iconkeeper installs a login item helper for reapplying icons after app updates. Approve it in System Settings > General > Login Items & Extensions. The optional privileged helper installs under /usr/local/lib/iconkeeper with a scoped /etc/sudoers.d rule; install or remove it from Settings.

    Changing icons for sealed system apps like Safari and Finder uses private IconServices cache APIs and needs administrator authorization. A macOS update may break that feature.
  EOS
end

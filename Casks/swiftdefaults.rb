# Generated from automation/templates/swiftdefaults.rb. Edit the template, not this file.
cask "swiftdefaults" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.3.0"
  sha256 arm:   "241fedd68676e4361b425c2c0ec021d9e5db5e158d4d018e456b445a4b6d8e29",
         intel: "80f4dec8639e531d377dc241ef7707cdfd3e5dc6ed56a80e15d83b316382957f"

  url "https://github.com/wiggly-sheets/swiftdefaults/releases/download/v#{version}/SwiftDefaults-#{version}-#{arch}.dmg"
  name "SwiftDefaults"
  desc "GUI for managing defaults"
  homepage "https://github.com/wiggly-sheets/swiftdefaults"

  depends_on macos: :sequoia

  app "SwiftDefaults.app"

  zap trash: [
    "~/Library/Application Support/SwiftDefaults",
    "~/Library/Preferences/com.wigglysheets.SwiftDefaults.plist",
  ]

  caveats <<~EOS
    SwiftDefaults is not notarized. macOS may block the first launch. If that happens, open it through System Settings > Privacy & Security, right-click the app and choose Open, or remove the quarantine attribute manually:

      xattr -dr com.apple.quarantine /Applications/SwiftDefaults.app

    Only run the quarantine command for apps you downloaded from a source you trust.
  EOS
end

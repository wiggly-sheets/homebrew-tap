# Generated from automation/templates/fluor.rb. Edit the template, not this file.
cask "fluor" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "2.8.2"
  sha256 arm:   "975a0388cf7bbf2ddb5c1842065663dd1d799a1f08ea72c9e6f6d4d60affe563",
         intel: "1451fdc6f4efea91f83b2211cd93deccf71b5a023c2f322d1e168394156363a0"

  url "https://github.com/wiggly-sheets/Fluor/releases/download/v#{version}/Fluor-#{version}-#{arch}.dmg"
  name "Fluor"
  desc "Make your function keys fit the app you're using"
  homepage "https://github.com/wiggly-sheets/fluor"

  depends_on macos: :tahoe

  app "Fluor.app"

  zap trash: [
    "~/Library/Application Support/Fluor",
    "~/Library/Preferences/com.zm.fluor.plist",
  ]

  caveats <<~EOS
    Fluor is ad-hoc signed and not notarized. macOS may block the first launch. If that happens, Control-click the app in Finder and choose Open, or remove the quarantine attribute manually:

      xattr -dr com.apple.quarantine "#{appdir}/Fluor.app"

    Only run the quarantine command for apps you downloaded from a source you trust.
  EOS
end

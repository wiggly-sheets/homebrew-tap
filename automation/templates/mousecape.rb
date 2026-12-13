# frozen_string_literal: true

# Generated from automation/templates/mousecape.rb. Edit the template, not this file.
cask "mousecape" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "VERSION_PLACEHOLDER"
  sha256 arm:   "SHA256_ARM_PLACEHOLDER",
         intel: "SHA256_INTEL_PLACEHOLDER"

  url "https://github.com/wiggly-sheets/Mousecape-swiftUI/releases/download/v#{version}/Mousecape-#{version}-#{arch}.dmg"
  name "Mousecape"
  desc "Customize macOS system cursors with themes, imports and a built-in editor"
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

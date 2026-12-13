# Generated from automation/templates/weatherdock.rb. Edit the template, not this file.
cask "weatherdock" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "3.0.0"
  sha256 arm:   "4b21a6617fd31085e68c56985d8ada95fa8a21ab8f40a96ac9285ab604e28eb5",
         intel: "9679038db7aee7abb3555f758cf5131ce4ef47afb501c7232adbe62fc0344b1b"

  url "https://github.com/wiggly-sheets/WeatherDock/releases/download/v#{version}/WeatherDock-#{version}-#{arch}.dmg"
  name "WeatherDock"
  desc "Weather, charts, rain radar and air quality in the menu bar"
  homepage "https://github.com/wiggly-sheets/WeatherDock"

  depends_on macos: :tahoe

  app "WeatherDock.app"

  zap trash: [
    "~/Library/Caches/com.astep.WeatherDock",
    "~/Library/HTTPStorages/com.astep.WeatherDock",
    "~/Library/Preferences/com.astep.WeatherDock.plist",
  ]

  caveats <<~EOS
    WeatherDock is ad-hoc signed and not notarized. macOS may block the first launch. If that happens, open it through System Settings > Privacy & Security, right-click the app and choose Open, or remove the quarantine attribute manually:

      xattr -dr com.apple.quarantine "#{appdir}/WeatherDock.app"

    Only run the quarantine command for apps you downloaded from a source you trust.
  EOS
end

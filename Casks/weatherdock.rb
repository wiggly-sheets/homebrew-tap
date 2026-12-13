# Generated from automation/templates/weatherdock.rb. Edit the template, not this file.
cask "weatherdock" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "3.1.5"
  sha256 arm:   "75b7d2e02de907e2a72e9990a9eb5dec8cb82e0697249d2162f680aa0b5c6dd3",
         intel: "6953c0460c5777e0c7bd1e542c6544826dfb7214fc9a02954904c12985662355"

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

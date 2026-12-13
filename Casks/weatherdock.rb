# Generated from automation/templates/weatherdock.rb. Edit the template, not this file.
cask "weatherdock" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "3.1.3"
  sha256 arm:   "8c8548678255e95251f95a1eea99c82b6ec633bd76f2fb67682af3e2c87562e2",
         intel: "3f0ce641919706564cfd9c779b98c5844d2c62e8b5ceb8d91b6d32c4a6edda8f"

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

# Generated from automation/templates/weatherdock.rb. Edit the template, not this file.
cask "weatherdock" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "3.3.0"
  sha256 arm:   "dd59987e619855e74ff9d222edb69a104de7bc0ce2c0b2cb1ae08bbc5bc92df8",
         intel: "46684e03e7aea1d584c883298315f005d913eb44022438ab4c19a1c7bc38e8a9"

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

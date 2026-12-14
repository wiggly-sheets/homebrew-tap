# Generated from automation/templates/weatherdock.rb. Edit the template, not this file.
cask "weatherdock" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "3.2.0"
  sha256 arm:   "7e286761b80ec61921a7c3bd353795632c6da62cbb158ff29f048acacb1d8513",
         intel: "9d769c243f6fc8519cc3afa2bd059b4fabc3b9a444077ce7da6a8ca7a6134ebf"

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

# Generated from automation/templates/air-battery.rb. Edit the template, not this file.
cask "air-battery" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "1.7.0"
  sha256 arm:   "71b8c727b30809f697f4ba3d343e711c3701daf73454bfab1320e87e2eb292e2",
         intel: "035dda2cd06326c42878f52b39922aec9348c77d656b3e4bcbfe649c5b039f1f"

  url "https://github.com/wiggly-sheets/Air-Battery/releases/download/v#{version}/AirBattery-#{version}-#{arch}.dmg"
  name "AirBattery"
  desc "Show battery levels of all devices in the menu bar, Dock and widgets"
  homepage "https://github.com/wiggly-sheets/Air-Battery"

  depends_on macos: :sonoma

  app "AirBattery.app"

  zap trash: [
    "~/Library/Containers/com.callieskye.AirBattery.widget",
    "~/Library/Preferences/com.callie.skye.AirBatteryHelper.plist",
    "~/Library/Preferences/com.callieskye.AirBattery.plist",
    "~/Library/Preferences/com.callieskye.AirBattery.widget.plist",
  ]

  caveats <<~EOS
    AirBattery is ad-hoc signed and not notarized. macOS may block the first launch. If that happens, open it through System Settings > Privacy & Security, right-click the app and choose Open, or remove the quarantine attribute manually:

      xattr -dr com.apple.quarantine "#{appdir}/AirBattery.app"

    Only run the quarantine command for apps you downloaded from a source you trust.

    The optional no-password Low Power Mode toggle writes /etc/sudoers.d/airbattery. Remove that rule with:

      sudo rm /etc/sudoers.d/airbattery
  EOS
end

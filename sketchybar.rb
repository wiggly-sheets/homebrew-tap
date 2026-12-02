# Generated from automation/templates/sketchybar.rb.tmpl. Edit the template, not this file.
# Homebrew formula for the wiggly-sheets SketchyBar fork.
#
# SketchyBar is a command line program and a background agent, so it is a
# formula rather than a cask.
#
# Install with: brew install wiggly-sheets/homebrew-tap/sketchybar
#
# This formula shares its name with felixkratz/formulae/sketchybar, so install
# and upgrade it with the fully qualified name to avoid picking up that tap.
# The .tmpl suffix keeps the lint of the tap from reading this file as a second
# copy of the formula.

class Sketchybar < Formula
  desc "Scriptable status bar replacement"
  homepage "https://github.com/wiggly-sheets/SketchyBar"

  if Hardware::CPU.arm?
    url "https://github.com/wiggly-sheets/SketchyBar/releases/download/v2.28.0/sketchybar-2.28.0-arm64-macos.gz"
    sha256 "9c6f95c3abf3cbedb4d89326efb2e3483db719baf4fd3097dab2f7fe85883c55"
  else
    url "https://github.com/wiggly-sheets/SketchyBar/releases/download/v2.28.0/sketchybar-2.28.0-x86_64-macos.gz"
    sha256 "cc60e837b0c2b8b51bb39722c8db8ba71e95bc4aaee164c21242209d4997539e"
  end

  head "https://github.com/wiggly-sheets/SketchyBar.git", branch: "master"

  depends_on macos: :big_sur

  def install
    # The gzip header carries no mode, so the staged file arrives as 0644.
    binary = Dir["sketchybar-*macos"].first || "sketchybar"
    bin.install binary => "sketchybar"
    chmod 0555, bin/"sketchybar"
  end

  # brew services start sketchybar runs the bar as a login agent.
  service do
    run [opt_bin/"sketchybar"]
    keep_alive true
    process_type :interactive
  end

  test do
    assert_match "sketchybar-v", shell_output("#{bin}/sketchybar --version")
  end
end

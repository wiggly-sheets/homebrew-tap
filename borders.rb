# Generated from automation/templates/borders.rb.tmpl. Edit the template, not this file.
# Homebrew formula for JankyBorders.
#
# borders is a command-line tool that draws window borders, so it is a formula
# rather than a cask.
#
# Install with: brew install wiggly-sheets/homebrew-tap/borders
#
# The .tmpl suffix keeps the lint of the tap from reading this file as a second
# copy of the formula.

class Borders < Formula
  desc "Window borders for tiling window managers"
  homepage "https://github.com/wiggly-sheets/JankyBorders"

  # No version stanza: Homebrew scans the version from the asset name in the URL.
  if Hardware::CPU.arm?
    url "https://github.com/wiggly-sheets/JankyBorders/releases/download/v2.0.0/borders-2.0.0-arm64-macos.gz"
    sha256 "2079fb935cda3366645b737d0fbd7b6c2027c789a61705786eea41b1b0ae1fc6"
  else
    url "https://github.com/wiggly-sheets/JankyBorders/releases/download/v2.0.0/borders-2.0.0-x86_64-macos.gz"
    sha256 "3d8b0a800793761eb42fc772d5abdc92345c3437e46f5f88e00ba13dc78551c9"
  end

  head "https://github.com/wiggly-sheets/JankyBorders"

  depends_on macos: :sonoma

  def install
    bin.install Dir["borders-*macos"].first => "borders"
  end

  test do
    assert_match "borders-v", shell_output("#{bin}/borders --version")
    system "#{bin}/borders", "--help"
  end
end

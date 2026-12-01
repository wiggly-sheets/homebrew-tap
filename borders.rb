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
  url "https://github.com/wiggly-sheets/JankyBorders/releases/download/v2.0.0/borders-2.0.0-macos.gz"
  sha256 "b1c277675810b4d31abde2a702f85fa8b3e1e444c274f35e3afd9a17a1a780b3"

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

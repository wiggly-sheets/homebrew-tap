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

  # The explicit version lets the generator recognise its own previous output.
  version "2.0.1"

  if Hardware::CPU.arm?
    url "https://github.com/wiggly-sheets/JankyBorders/releases/download/v2.0.1/borders-2.0.1-arm64-macos.gz"
    sha256 "7bd8582758af0dc7a755566f99de148ff5addfc701e1d17bb64c9bbfef9e6f8c"
  else
    url "https://github.com/wiggly-sheets/JankyBorders/releases/download/v2.0.1/borders-2.0.1-x86_64-macos.gz"
    sha256 "cdab07e0948ce132310da203632a046d2bdc6864150030c67de641152a6cde61"
  end

  head "https://github.com/wiggly-sheets/JankyBorders"

  depends_on macos: :sonoma

  def install
    # Releases up to 2.0.1 stored their original name in the gzip header, so
    # Homebrew's gunzip -N restores "borders" instead of the asset name.
    binary = Dir["borders-*macos"].first || "borders"
    bin.install binary => "borders"
    # The gzip header carries no mode, so the staged file arrives as 0644.
    chmod 0555, bin/"borders"
  end

  test do
    assert_match "borders-v", shell_output("#{bin}/borders --version")
    system "#{bin}/borders", "--help"
  end
end

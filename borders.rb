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

  if Hardware::CPU.arm?
    url "https://github.com/wiggly-sheets/JankyBorders/releases/download/v2.1.1/borders-2.1.1-arm64-macos.gz"
    sha256 "7bf38ff64fa868ff4c9d5d949b6ed13af01ec20193a578e184bcbf9dd6599858"
  else
    url "https://github.com/wiggly-sheets/JankyBorders/releases/download/v2.1.1/borders-2.1.1-x86_64-macos.gz"
    sha256 "57b5c0d6bffcc72fdcf775b30fd6af86644d0d868cf10a74b6423ffc7e53de0a"
  end

  head "https://github.com/wiggly-sheets/JankyBorders"

  depends_on macos: :sonoma

  service do
    run [opt_bin/"borders"]
    keep_alive true
    environment_variables PATH: std_service_path_env
    log_path var/"log/borders.log"
    error_log_path var/"log/borders.log"
  end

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

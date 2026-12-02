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
    url "https://github.com/wiggly-sheets/JankyBorders/releases/download/v2.1.2/borders-2.1.2-arm64-macos.gz"
    sha256 "fae10b349027ff63d47ff9aaa05cc83aa4c8680b2e833d89b25e5faf91c8fe65"
  else
    url "https://github.com/wiggly-sheets/JankyBorders/releases/download/v2.1.2/borders-2.1.2-x86_64-macos.gz"
    sha256 "afb16e45900058c4f732c83a864a06b6b5b4820d41dba0db90a6e92d983e5701"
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

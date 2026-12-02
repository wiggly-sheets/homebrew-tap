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
    url "https://github.com/wiggly-sheets/SketchyBar/releases/download/v2.31.1/sketchybar-2.31.1-arm64-macos.gz"
    sha256 "c29183023edc8ab17b291349ffd0680ab3bb669d8382273ada2a81be820cd6cf"
  else
    url "https://github.com/wiggly-sheets/SketchyBar/releases/download/v2.31.1/sketchybar-2.31.1-x86_64-macos.gz"
    sha256 "56f355df3e20163c8c86288745d73cf33eb5195db1008bcd028705246581c8de"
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

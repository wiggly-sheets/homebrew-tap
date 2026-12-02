# Generated from automation/templates/sketchybar-fork.rb.tmpl. Edit the template, not this file.
# Homebrew formula for the wiggly-sheets SketchyBar fork.
#
# SketchyBar is a command line program and a background agent, so it is a
# formula rather than a cask.
#
# Install with: brew install wiggly-sheets/homebrew-tap/sketchybar-fork
#
# The name carries the fork because the upstream formula owns "sketchybar".
# The .tmpl suffix keeps the lint of the tap from reading this file as a second
# copy of the formula.

class SketchybarFork < Formula
  desc "Scriptable status bar replacement"
  homepage "https://github.com/wiggly-sheets/SketchyBar"

  # The explicit version lets the generator recognise its own previous output.
  version "2.25.0"

  if Hardware::CPU.arm?
    url "https://github.com/wiggly-sheets/SketchyBar/releases/download/v2.25.0/sketchybar-2.25.0-arm64-macos.gz"
    sha256 "d0d09e7298af05d301e0e8518b144d8d12f7ed5b964098b971e7d69e68a23615"
  else
    url "https://github.com/wiggly-sheets/SketchyBar/releases/download/v2.25.0/sketchybar-2.25.0-x86_64-macos.gz"
    sha256 "98f1b004b335e743cb71278be856b71015fcb2fdbd1a5c7e2ea11a107d17f3ca"
  end

  head "https://github.com/wiggly-sheets/SketchyBar.git", branch: "master"

  depends_on macos: :big_sur

  # Homebrew dropped the "formula:" keyword; this form resolves the upstream
  # formula from any tap and warns only when it is actually linked.
  conflicts_with "sketchybar"

  def install
    # The gzip header carries no mode, so the staged file arrives as 0644.
    binary = Dir["sketchybar-*macos"].first || "sketchybar"
    bin.install binary => "sketchybar"
    chmod 0555, bin/"sketchybar"
  end

  test do
    assert_match "sketchybar-v", shell_output("#{bin}/sketchybar --version")
  end
end

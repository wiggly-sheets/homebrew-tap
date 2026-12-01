# Generated from automation/templates/tfm.rb.tmpl. Edit the template, not this file.
# Homebrew formula for tfm-tui-mac.
#
# tfm is a CLI tool, not a GUI app, so it is a formula rather than a cask.
# Install with: brew install wiggly-sheets/homebrew-tap/tfm
#
# The .tmpl suffix keeps the lint of the tap from reading this file as a second
# copy of the formula.

class Tfm < Formula
  desc "Mouse-first terminal file manager"
  homepage "https://github.com/wiggly-sheets/tfm-tui-mac"

  # No version stanza: Homebrew scans the version from the asset name in the URL.
  if Hardware::CPU.arm?
    url "https://github.com/wiggly-sheets/tfm-tui-mac/releases/download/v1.1.1/tfm-1.1.1-arm64-macos.gz"
    sha256 "7e43cb7d90551ee25771af67ad9a04b7c8e2fda6d0e3eb6a18c06c5dcc769609"
  else
    url "https://github.com/wiggly-sheets/tfm-tui-mac/releases/download/v1.1.1/tfm-1.1.1-x86_64-macos.gz"
    sha256 "12ca2bf2ef946310856e4f75fcce3ba1eb9863ec0d716f5d98944e713e83b07c"
  end

  head "https://github.com/wiggly-sheets/tfm-tui-mac"

  depends_on macos: :ventura

  def install
    # The gzip header may restore a name of its own, so fall back to "tfm".
    binary = Dir["tfm-*macos"].first || "tfm"
    bin.install binary => "tfm"
    # The gzip header carries no mode, so the staged file arrives as 0644.
    chmod 0555, bin/"tfm"
  end

  test do
    system "#{bin}/tfm", "--version"
  end
end

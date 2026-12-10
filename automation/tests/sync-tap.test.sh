#!/usr/bin/env bash
#
# Check the report of the generator on fixture releases. gh, the checksum
# download and the Homebrew style check are replaced by stubs, so the test
# needs no network, no release and no Homebrew. Run it with:
#
#   automation/tests/sync-tap.test.sh
#
# The fixtures cover a missing tap file being created, a checksum disagreement
# being refused, a hand edit being refused, a version bump from an older
# release being accepted, a dual architecture cask, a formula that carries its
# version in the release URL only, an apply run against a local origin, the
# abort of an apply run on a dirty working tree, and a configuration that is
# rejected before any network call.
set -euo pipefail

test_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
generator="${test_dir}/../sync-tap.sh"
generator_python="${test_dir}/../sync_tap.py"
digest="0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
mismatch="0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdee"
old_digest="fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210"
status=0

work_dir="$(mktemp -d)"
trap 'rm -rf "${work_dir}"' EXIT

fail()
{
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

expect_status()
{
  local expected="$1"
  if [[ "${status}" -ne "${expected}" ]]
  then
    fail "the generator exited ${status}, expected ${expected}"
  fi
}

expect_line()
{
  local text="$1"
  local report="$2"
  if ! grep -qF -- "${text}" "${report}"
  then
    fail "the report does not hold the line '${text}'"
  fi
}

# fixture_skeleton makes a tap clone with the generator, the stubs in bin/ and
# a git repository, so that the apply scenarios can commit into it.
fixture_skeleton()
{
  local repo="$1"

  mkdir -p "${repo}/automation/templates" "${repo}/Casks" "${repo}/bin" "${repo}/fixture"
  git init -q "${repo}"
  git -C "${repo}" config user.name "Generator Test"
  git -C "${repo}" config user.email "generator-test@example.com"
  cp "${generator}" "${repo}/automation/sync-tap.sh"
  cp "${generator_python}" "${repo}/automation/sync_tap.py"
  chmod +x "${repo}/automation/sync-tap.sh"

  # The stub answers the endpoint of a release and the endpoint of an asset and
  # records every call, so a scenario can assert how often the generator asked.
  cat >"${repo}/bin/gh" <<'GH'
#!/usr/bin/env bash
set -euo pipefail

endpoint="$2"
printf '%s\n' "${endpoint}" >>"${FIXTURE_CALL_LOG}"
if [[ "${endpoint}" == *"/releases/assets/"* ]]
then
  exec cat "${FIXTURE_DIR}/checksums.txt"
fi
if [[ "${endpoint}" == *"/releases/latest"* ]]
then
  cat "${FIXTURE_DIR}/tag.txt"
  exec cat "${FIXTURE_DIR}/assets.tsv"
fi
printf 'gh: unexpected endpoint %s\n' "${endpoint}" >&2
exit 1
GH

  # The style check is the job of the tap's CI, not of this test.
  printf '#!/usr/bin/env bash\nexit 0\n' >"${repo}/bin/brew"
  chmod +x "${repo}/bin/gh" "${repo}/bin/brew"
}

# single_product writes a product with one asset, its template and the release
# data of version 1.2.3.
single_product()
{
  local repo="$1"
  local api_digest="$2"
  local sidecar_digest="$3"

  cat >"${repo}/automation/products.json" <<'JSON'
{
  "products": [
    {
      "name": "example",
      "repo": "fixture/example",
      "kind": "cask",
      "template": "automation/templates/example.rb",
      "target": "Casks/example.rb",
      "assets": [
        {
          "pattern": "Example-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    }
  ]
}
JSON

  cat >"${repo}/automation/templates/example.rb" <<'RUBY'
# frozen_string_literal: true

# Generated from automation/templates/example.rb. Edit the template, not this file.
cask "example" do
  version "VERSION_PLACEHOLDER"
  sha256 "SHA256_PLACEHOLDER"

  url "https://github.com/fixture/example/releases/download/v#{version}/Example-#{version}.dmg"
  name "Example"
  desc "Example cask for the generator test"
  homepage "https://github.com/fixture/example"

  app "Example.app"
end
RUBY

  printf 'v1.2.3\n' >"${repo}/fixture/tag.txt"
  printf '%s  Example-1.2.3.dmg\n' "${sidecar_digest}" >"${repo}/fixture/checksums.txt"
  printf 'Example-1.2.3.dmg\tsha256:%s\t101\nchecksums.txt\tsha256:%s\t102\n' \
    "${api_digest}" "${api_digest}" >"${repo}/fixture/assets.tsv"
}

fixture_repo()
{
  local repo="$1"

  fixture_skeleton "${repo}"
  single_product "${repo}" "$2" "$3"
}

# dual_product writes a product with an arm64 and an intel asset and the
# release data of version 1.2.3.
dual_product()
{
  local repo="$1"
  local api_digest="$2"
  local arm_sidecar="$3"
  local intel_sidecar="$4"

  cat >"${repo}/automation/products.json" <<'JSON'
{
  "products": [
    {
      "name": "dual",
      "repo": "fixture/dual",
      "kind": "cask",
      "template": "automation/templates/dual.rb",
      "target": "Casks/dual.rb",
      "assets": [
        {
          "pattern": "Dual-{version}-arm64.dmg",
          "placeholder": "SHA256_ARM_PLACEHOLDER"
        },
        {
          "pattern": "Dual-{version}-x86_64.dmg",
          "placeholder": "SHA256_INTEL_PLACEHOLDER"
        }
      ]
    }
  ]
}
JSON

  cat >"${repo}/automation/templates/dual.rb" <<'RUBY'
# frozen_string_literal: true

# Generated from automation/templates/dual.rb. Edit the template, not this file.
cask "dual" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "VERSION_PLACEHOLDER"
  sha256 arm:   "SHA256_ARM_PLACEHOLDER",
         intel: "SHA256_INTEL_PLACEHOLDER"

  url "https://github.com/fixture/dual/releases/download/v#{version}/Dual-#{version}-#{arch}.dmg"
  name "Dual"
  desc "Dual architecture cask for the generator test"
  homepage "https://github.com/fixture/dual"

  app "Dual.app"
end
RUBY

  printf 'v1.2.3\n' >"${repo}/fixture/tag.txt"
  printf '%s  Dual-1.2.3-arm64.dmg\n%s  Dual-1.2.3-x86_64.dmg\n' \
    "${arm_sidecar}" "${intel_sidecar}" >"${repo}/fixture/checksums.txt"
  printf 'Dual-1.2.3-arm64.dmg\tsha256:%s\t201\nDual-1.2.3-x86_64.dmg\tsha256:%s\t202\nchecksums.txt\tsha256:%s\t203\n' \
    "${api_digest}" "${api_digest}" "${api_digest}" >"${repo}/fixture/assets.tsv"
}

# formula_product writes a formula whose version reaches the tap file through
# the release URL only, because a formula has no version stanza.
formula_product()
{
  local repo="$1"
  local api_digest="$2"

  cat >"${repo}/automation/products.json" <<'JSON'
{
  "products": [
    {
      "name": "example-formula",
      "repo": "fixture/example-formula",
      "kind": "formula",
      "template": "automation/templates/example.rb.tmpl",
      "target": "example.rb",
      "assets": [
        {
          "pattern": "Example-{version}-arm64-macos.gz",
          "placeholder": "SHA256_ARM_PLACEHOLDER"
        },
        {
          "pattern": "Example-{version}-x86_64-macos.gz",
          "placeholder": "SHA256_INTEL_PLACEHOLDER"
        }
      ]
    }
  ]
}
JSON

  cat >"${repo}/automation/templates/example.rb.tmpl" <<'RUBY'
# Generated from automation/templates/example.rb.tmpl. Edit the template, not this file.
class Example < Formula
  desc "Example formula for the generator test"
  homepage "https://github.com/fixture/example-formula"

  if Hardware::CPU.arm?
    url "https://github.com/fixture/example-formula/releases/download/vVERSION_PLACEHOLDER/Example-VERSION_PLACEHOLDER-arm64-macos.gz"
    sha256 "SHA256_ARM_PLACEHOLDER"
  else
    url "https://github.com/fixture/example-formula/releases/download/vVERSION_PLACEHOLDER/Example-VERSION_PLACEHOLDER-x86_64-macos.gz"
    sha256 "SHA256_INTEL_PLACEHOLDER"
  end

  def install
    bin.install "example"
  end

  test do
    system "#{bin}/example", "--version"
  end
end
RUBY

  printf 'v1.2.3\n' >"${repo}/fixture/tag.txt"
  printf '%s  Example-1.2.3-arm64-macos.gz\n%s  Example-1.2.3-x86_64-macos.gz\n' \
    "${api_digest}" "${api_digest}" >"${repo}/fixture/checksums.txt"
  printf 'Example-1.2.3-arm64-macos.gz\tsha256:%s\t301\nExample-1.2.3-x86_64-macos.gz\tsha256:%s\t302\nchecksums.txt\tsha256:%s\t303\n' \
    "${api_digest}" "${api_digest}" "${api_digest}" >"${repo}/fixture/assets.tsv"
}

run_generator()
{
  local repo="$1"
  shift
  status=0
  (
    cd "${repo}"
    FIXTURE_DIR="${repo}/fixture" \
      FIXTURE_CALL_LOG="${repo}/calls.log" \
      PATH="${GENERATOR_PATH:-${repo}/bin:${PATH}}" \
      automation/sync-tap.sh "$@"
  ) >"${repo}/report.txt" 2>&1 || status=$?
}

# count_calls prints how often the generator asked gh for the given endpoint.
count_calls()
{
  local repo="$1"
  local endpoint="$2"
  if [[ ! -f "${repo}/calls.log" ]]
  then
    printf '0\n'
    return
  fi
  grep -cF -- "${endpoint}" "${repo}/calls.log" || true
}

# write_cask writes a tap file that the generator renders, but with a
# description, version and digest of the test's choosing.
write_cask()
{
  local repo="$1"
  local description="$2"
  local version="$3"
  local sha256="$4"

  cat >"${repo}/Casks/example.rb" <<CASKE
# Generated from automation/templates/example.rb. Edit the template, not this file.
cask "example" do
  version "${version}"
  sha256 "${sha256}"

  url "https://github.com/fixture/example/releases/download/v#{version}/Example-#{version}.dmg"
  name "Example"
  desc "${description}"
  homepage "https://github.com/fixture/example"

  app "Example.app"
end
CASKE
}

# A missing tap file is rendered from the template, counted as changed and not
# written by the dry run. The release is read once.
repo="${work_dir}/create"
fixture_repo "${repo}" "${digest}" "${digest}"
run_generator "${repo}"
expect_status 0
expect_line "Rendered file: new, the tap has no Casks/example.rb yet" "${repo}/report.txt"
expect_line "Rendered files changed: 1" "${repo}/report.txt"
expect_line "Dry run finished. Nothing was written to the tap." "${repo}/report.txt"
if [[ -e "${repo}/Casks/example.rb" ]]
then
  fail "the dry run wrote Casks/example.rb"
fi
if [[ "$(count_calls "${repo}" "/releases/latest")" -ne 1 ]]
then
  fail "the generator did not read the release exactly once"
fi
if [[ "$(count_calls "${repo}" "/releases/assets/")" -ne 1 ]]
then
  fail "the generator did not download the checksum file exactly once"
fi

# A checksum file that disagrees with the digest of the release skips the
# product and fails the run.
repo="${work_dir}/mismatch"
fixture_repo "${repo}" "${digest}" "${mismatch}"
run_generator "${repo}"
expect_status 1
expect_line "FAILED, the checksum file says" "${repo}/report.txt"
expect_line "Result: FAILED, nothing was written for this product." "${repo}/report.txt"
expect_line "The dry run ends with a failure because a product was skipped." "${repo}/report.txt"

# A tap file that differs from the template in a line the generator does not
# own is left alone, and the run fails.
repo="${work_dir}/hand-edit"
fixture_repo "${repo}" "${digest}" "${digest}"
write_cask "${repo}" "Hand edited description" "1.2.3" "${digest}"
run_generator "${repo}"
expect_status 1
expect_line "differs from the tap in more than the marker" "${repo}/report.txt"
if ! grep -qF 'desc "Hand edited description"' "${repo}/Casks/example.rb"
then
  fail "the hand edit did not survive the run"
fi

# A tap file from an older release differs from the new render only in the
# version and the digest. The generator re-renders the template with the
# values in the tap to prove it was not edited by hand, accepts the new
# release and counts it as changed. The dry run still writes nothing.
repo="${work_dir}/version-bump"
fixture_repo "${repo}" "${digest}" "${digest}"
write_cask "${repo}" "Example cask for the generator test" "1.2.2" "${old_digest}"
run_generator "${repo}"
expect_status 0
expect_line "Rendered file: generated for version 1.2.2, the new release updates it" "${repo}/report.txt"
expect_line "Rendered files changed: 1" "${repo}/report.txt"
expect_line "Dry run finished. Nothing was written to the tap." "${repo}/report.txt"
grep -qF 'version "1.2.2"' "${repo}/Casks/example.rb" || fail "the dry run changed the version in the tap"
grep -qF "sha256 \"${old_digest}\"" "${repo}/Casks/example.rb" || fail "the dry run changed the digest in the tap"

# A dual architecture cask is cross-checked line by line: the arm digest
# agrees, the intel digest does not, and the product is skipped.
repo="${work_dir}/dual"
fixture_skeleton "${repo}"
dual_product "${repo}" "${digest}" "${digest}" "${mismatch}"
run_generator "${repo}"
expect_status 1
expect_line "Dual-1.2.3-arm64.dmg: the checksum file agrees" "${repo}/report.txt"
expect_line "Dual-1.2.3-x86_64.dmg: FAILED, the checksum file says" "${repo}/report.txt"
# The arm line agreed, so the counter holds one match even though the product
# failed on the intel line.
expect_line "Digest cross-checks:    1 matched" "${repo}/report.txt"
if [[ -e "${repo}/Casks/dual.rb" ]]
then
  fail "the dry run wrote Casks/dual.rb"
fi

# A dual template that repeats the arm placeholder on the intel line renders
# the arm digest twice. The count and the set still look right, so only the
# multiset check refuses it, and the intel digest is named in the failure.
repo="${work_dir}/dual-malformed"
fixture_skeleton "${repo}"
dual_product "${repo}" "${digest}" "${digest}" "${mismatch}"
printf 'Dual-1.2.3-arm64.dmg\tsha256:%s\t201\nDual-1.2.3-x86_64.dmg\tsha256:%s\t202\nchecksums.txt\tsha256:%s\t203\n' \
  "${digest}" "${mismatch}" "${digest}" >"${repo}/fixture/assets.tsv"
printf '%s  Dual-1.2.3-arm64.dmg\n%s  Dual-1.2.3-x86_64.dmg\n' \
  "${digest}" "${mismatch}" >"${repo}/fixture/checksums.txt"
cat >"${repo}/automation/templates/dual.rb" <<'RUBY'
# frozen_string_literal: true

# Generated from automation/templates/dual.rb. Edit the template, not this file.
# The intel checksum placeholder is SHA256_INTEL_PLACEHOLDER.
cask "dual" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "VERSION_PLACEHOLDER"
  sha256 arm:   "SHA256_ARM_PLACEHOLDER",
         intel: "SHA256_ARM_PLACEHOLDER"

  url "https://github.com/fixture/dual/releases/download/v#{version}/Dual-#{version}-#{arch}.dmg"
  name "Dual"
  desc "Malformed dual architecture cask for the generator test"
  homepage "https://github.com/fixture/dual"

  app "Dual.app"
end
RUBY
run_generator "${repo}"
expect_status 1
expect_line "the checksum ${mismatch} did not reach the rendered file" "${repo}/report.txt"
expect_line "Products failed:        1" "${repo}/report.txt"
if grep -qF 'Traceback' "${repo}/report.txt"
then
  fail "the report holds a traceback for a malformed dual template"
fi
if [[ -e "${repo}/Casks/dual.rb" ]]
then
  fail "the dry run wrote Casks/dual.rb"
fi

# A dual template with the placeholders swapped renders both digests on the
# wrong lines. The multiset still matches, so only the ordered comparison
# refuses it, and the first mismatched position is named.
repo="${work_dir}/dual-swapped"
fixture_skeleton "${repo}"
dual_product "${repo}" "${digest}" "${digest}" "${mismatch}"
printf 'Dual-1.2.3-arm64.dmg\tsha256:%s\t201\nDual-1.2.3-x86_64.dmg\tsha256:%s\t202\nchecksums.txt\tsha256:%s\t203\n' \
  "${digest}" "${mismatch}" "${digest}" >"${repo}/fixture/assets.tsv"
printf '%s  Dual-1.2.3-arm64.dmg\n%s  Dual-1.2.3-x86_64.dmg\n' \
  "${digest}" "${mismatch}" >"${repo}/fixture/checksums.txt"
cat >"${repo}/automation/templates/dual.rb" <<'RUBY'
# frozen_string_literal: true

# Generated from automation/templates/dual.rb. Edit the template, not this file.
cask "dual" do
  arch = on_arch_conditional arm: "arm64", intel: "x86_64"

  version "VERSION_PLACEHOLDER"
  sha256 arm:   "SHA256_INTEL_PLACEHOLDER",
         intel: "SHA256_ARM_PLACEHOLDER"

  url "https://github.com/fixture/dual/releases/download/v#{version}/Dual-#{version}-#{arch}.dmg"
  name "Dual"
  desc "Swapped dual architecture cask for the generator test"
  homepage "https://github.com/fixture/dual"

  app "Dual.app"
end
RUBY
run_generator "${repo}"
expect_status 1
expect_line "the checksum at position 1 is ${mismatch}, expected ${digest}" "${repo}/report.txt"
expect_line "Products failed:        1" "${repo}/report.txt"
if grep -qF 'Traceback' "${repo}/report.txt"
then
  fail "the report holds a traceback for a swapped dual template"
fi
if [[ -e "${repo}/Casks/dual.rb" ]]
then
  fail "the dry run wrote Casks/dual.rb"
fi

# A formula has no version stanza, so the version of the tap file comes from
# the release URL. The old render proof accepts the version bump anyway.
repo="${work_dir}/formula"
fixture_skeleton "${repo}"
formula_product "${repo}" "${digest}"
cat >"${repo}/example.rb" <<RUBY
# Generated from automation/templates/example.rb.tmpl. Edit the template, not this file.
class Example < Formula
  desc "Example formula for the generator test"
  homepage "https://github.com/fixture/example-formula"

  if Hardware::CPU.arm?
    url "https://github.com/fixture/example-formula/releases/download/v1.2.2/Example-1.2.2-arm64-macos.gz"
    sha256 "${old_digest}"
  else
    url "https://github.com/fixture/example-formula/releases/download/v1.2.2/Example-1.2.2-x86_64-macos.gz"
    sha256 "${old_digest}"
  end

  def install
    bin.install "example"
  end

  test do
    system "#{bin}/example", "--version"
  end
end
RUBY
run_generator "${repo}"
expect_status 0
expect_line "Rendered file: generated for version 1.2.2, the new release updates it" "${repo}/report.txt"
expect_line "Rendered files changed: 1" "${repo}/report.txt"
grep -qF "/download/v1.2.2/" "${repo}/example.rb" || fail "the dry run changed the formula in the tap"

# An apply run writes the target, commits it and pushes it to the origin. A
# pre-existing untracked file that is not a target is tolerated, and the tap
# file that the run wrote is reported as identical by the next dry run.
repo="${work_dir}/apply"
origin="${work_dir}/apply-origin.git"
git init -q --bare "${origin}"
fixture_repo "${repo}" "${digest}" "${digest}"
printf '# fixture readme\n' >"${repo}/README.md"
git -C "${repo}" add -A
git -C "${repo}" commit -q -m "fixture"
git -C "${repo}" remote add origin "${origin}"
printf 'untracked but not a target\n' >"${repo}/notes.txt"
run_generator "${repo}" --apply
expect_status 0
expect_line "The tap is up to date and the commit was pushed to origin main." "${repo}/report.txt"
if [[ ! -f "${repo}/Casks/example.rb" ]]
then
  fail "the apply run did not write Casks/example.rb"
fi
if [[ "$(git -C "${repo}" log -1 --format=%s)" != "chore(tap): sync casks to the latest upstream releases" ]]
then
  fail "the apply run did not make the expected commit"
fi
commit_body="$(git -C "${repo}" log -1 --format=%B)"
if ! grep -qF "example: updated to 1.2.3" <<<"${commit_body}"
then
  fail "the commit message does not name the product"
fi
if [[ "$(git -C "${repo}" show --name-only --format= HEAD)" != "Casks/example.rb" ]]
then
  fail "the commit holds more than the target file"
fi
if [[ "$(git --git-dir="${origin}" rev-parse main)" != "$(git -C "${repo}" rev-parse HEAD)" ]]
then
  fail "the commit did not reach the origin"
fi
worktree_status="$(git -C "${repo}" status --porcelain)"
if grep -qv '^?? ' <<<"${worktree_status}"
then
  fail "the apply run left tracked changes in the working tree"
fi
if ! grep -qxF '?? notes.txt' <<<"${worktree_status}"
then
  fail "the untracked file did not survive the apply run"
fi

# The tap file that the apply run wrote is the render of the same release, so
# the next dry run reports it as identical.
run_generator "${repo}"
expect_status 0
expect_line "Rendered file: identical to the tap file" "${repo}/report.txt"
expect_line "No changes: every rendered file is already in the tap." "${repo}/report.txt"

# An apply run aborts before it writes anything when the working tree already
# holds a tracked change that the script did not make.
repo="${work_dir}/apply-dirty"
fixture_repo "${repo}" "${digest}" "${digest}"
write_cask "${repo}" "Example cask for the generator test" "1.2.2" "${old_digest}"
printf '# fixture readme\n' >"${repo}/README.md"
git -C "${repo}" add -A
git -C "${repo}" commit -q -m "fixture"
cp "${repo}/Casks/example.rb" "${work_dir}/target-before.rb"
printf '\na local change\n' >>"${repo}/README.md"
cp "${repo}/README.md" "${work_dir}/readme-before.md"
run_generator "${repo}" --apply
expect_status 1
expect_line "ERROR: the working tree holds changes that this script did not make." "${repo}/report.txt"
cmp -s "${work_dir}/target-before.rb" "${repo}/Casks/example.rb" ||
  fail "the aborted apply run changed the tap target"
cmp -s "${work_dir}/readme-before.md" "${repo}/README.md" ||
  fail "the aborted apply run changed the dirty file"
if [[ "$(git -C "${repo}" log -1 --format=%s)" != "fixture" ]]
then
  fail "the aborted apply run made a commit"
fi

# A target spelled with a leading ./ is canonicalised at load, so the apply
# run writes, commits and pushes the file at its canonical path.
repo="${work_dir}/apply-dotpath"
origin="${work_dir}/apply-dotpath-origin.git"
git init -q --bare "${origin}"
fixture_repo "${repo}" "${digest}" "${digest}"
cat >"${repo}/automation/products.json" <<'JSON'
{
  "products": [
    {
      "name": "example",
      "repo": "fixture/example",
      "kind": "cask",
      "template": "automation/templates/example.rb",
      "target": "./Casks/example.rb",
      "assets": [
        {
          "pattern": "Example-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    }
  ]
}
JSON
printf '# fixture readme\n' >"${repo}/README.md"
git -C "${repo}" add -A
git -C "${repo}" commit -q -m "fixture"
git -C "${repo}" remote add origin "${origin}"
run_generator "${repo}" --apply
expect_status 0
expect_line "The tap is up to date and the commit was pushed to origin main." "${repo}/report.txt"
expect_line "  Target:              Casks/example.rb" "${repo}/report.txt"
if [[ ! -f "${repo}/Casks/example.rb" ]]
then
  fail "the apply run did not write Casks/example.rb"
fi
if [[ "$(git -C "${repo}" log -1 --format=%s)" != "chore(tap): sync casks to the latest upstream releases" ]]
then
  fail "the apply run did not make the expected commit"
fi
origin_tree="$(git --git-dir="${origin}" ls-tree -r --name-only main)"
if ! grep -qxF 'Casks/example.rb' <<<"${origin_tree}"
then
  fail "the bare origin does not hold Casks/example.rb"
fi

# An apply run also refuses to overwrite a target that exists untracked. The
# fixture holds the old render of the release, so the product classifies as a
# version bump and the run reaches the apply step, where the untracked target
# aborts it before anything is written.
repo="${work_dir}/apply-untracked"
fixture_repo "${repo}" "${digest}" "${digest}"
printf '# fixture readme\n' >"${repo}/README.md"
git -C "${repo}" add -A
git -C "${repo}" commit -q -m "fixture"
write_cask "${repo}" "Example cask for the generator test" "1.2.2" "${old_digest}"
cp "${repo}/Casks/example.rb" "${work_dir}/sentinel-before.rb"
run_generator "${repo}" --apply
expect_status 1
expect_line "Casks/example.rb exists untracked; refusing to overwrite it." "${repo}/report.txt"
cmp -s "${work_dir}/sentinel-before.rb" "${repo}/Casks/example.rb" ||
  fail "the aborted apply run overwrote the untracked target"
if [[ "$(git -C "${repo}" log -1 --format=%s)" != "fixture" ]]
then
  fail "the aborted apply run made a commit"
fi

# When the write set does not show up in the working tree, the apply run rolls
# the copy back. The fixture ignores the target, so the copied file is invisible
# to git status and the commit that the run must not make never happens.
repo="${work_dir}/apply-ignored"
origin="${work_dir}/apply-ignored-origin.git"
git init -q --bare "${origin}"
fixture_repo "${repo}" "${digest}" "${digest}"
printf '# fixture readme\n' >"${repo}/README.md"
printf 'Casks/example.rb\n' >"${repo}/.gitignore"
git -C "${repo}" add -A
git -C "${repo}" commit -q -m "fixture"
git -C "${repo}" remote add origin "${origin}"
run_generator "${repo}" --apply
expect_status 1
expect_line "Casks/example.rb was written but the working tree does not show it." "${repo}/report.txt"
expect_line "ERROR: the tap was restored, because the write set did not match the working tree." "${repo}/report.txt"
if [[ -e "${repo}/Casks/example.rb" ]]
then
  fail "the rollback left the written target in the tap"
fi
if [[ "$(git -C "${repo}" log -1 --format=%s)" != "fixture" ]]
then
  fail "the aborted apply run made a commit"
fi
if git --git-dir="${origin}" rev-parse --verify -q main >/dev/null 2>&1
then
  fail "the aborted apply run pushed to the origin"
fi

# A lint tool that cannot run fails the product alone: the run reports the
# failure, still prints the summary and holds no traceback.
repo="${work_dir}/no-brew"
fixture_repo "${repo}" "${digest}" "${digest}"
chmod -x "${repo}/bin/brew"
# A non-executable stub is skipped while a real brew sits later in PATH, so
# this run uses a PATH that holds only the stub and the tools it needs.
tool_bin="${work_dir}/tools-bin"
mkdir -p "${tool_bin}"
for tool in git ruby python3
do
  ln -s "$(command -v "${tool}")" "${tool_bin}/${tool}"
done
GENERATOR_PATH="${repo}/bin:${tool_bin}:/usr/bin:/bin" run_generator "${repo}"
expect_status 1
expect_line "Result: FAILED, example: PermissionError" "${repo}/report.txt"
expect_line "Products failed:        1" "${repo}/report.txt"
expect_line "Digest cross-checks:    1 matched" "${repo}/report.txt"
if grep -qF 'Traceback' "${repo}/report.txt"
then
  fail "the report holds a traceback for a broken lint tool"
fi

# A tap file that is not valid UTF-8 is a hand edit, not a crash: the product
# fails, the summary is printed and no traceback escapes.
repo="${work_dir}/bad-utf8"
fixture_repo "${repo}" "${digest}" "${digest}"
write_cask "${repo}" "Example cask for the generator test" "1.2.2" "${old_digest}"
printf '\xff\xfe not utf-8\n' >>"${repo}/Casks/example.rb"
run_generator "${repo}"
expect_status 1
expect_line "differs from the tap in more than the marker" "${repo}/report.txt"
expect_line "Products failed:        1" "${repo}/report.txt"
if grep -qF 'Traceback' "${repo}/report.txt"
then
  fail "the report holds a traceback for a non-UTF-8 tap file"
fi

# Invalid UTF-8 in a template is a configuration error, rejected before any
# network call, with no traceback.
repo="${work_dir}/bad-template"
fixture_repo "${repo}" "${digest}" "${digest}"
printf '\xff\xfe\n' >>"${repo}/automation/templates/example.rb"
run_generator "${repo}"
expect_status 2
expect_line "the template automation/templates/example.rb cannot be read" "${repo}/report.txt"
if grep -qF 'Traceback' "${repo}/report.txt"
then
  fail "the report holds a traceback for a non-UTF-8 template"
fi

# Invalid UTF-8 in the configuration file is rejected the same way.
repo="${work_dir}/bad-config"
fixture_repo "${repo}" "${digest}" "${digest}"
printf '\xff' >>"${repo}/automation/products.json"
run_generator "${repo}"
expect_status 2
expect_line "is not valid JSON" "${repo}/report.txt"
if grep -qF 'Traceback' "${repo}/report.txt"
then
  fail "the report holds a traceback for a non-UTF-8 configuration"
fi

# Invalid UTF-8 in the checksum sidecar fails the product, not the run.
repo="${work_dir}/bad-sidecar"
fixture_repo "${repo}" "${digest}" "${digest}"
printf '%s  Example-1.2.3.dmg\xff\n' "${digest}" >"${repo}/fixture/checksums.txt"
run_generator "${repo}"
expect_status 1
expect_line "Products failed:        1" "${repo}/report.txt"
if grep -qF 'Traceback' "${repo}/report.txt"
then
  fail "the report holds a traceback for a non-UTF-8 sidecar"
fi

if [[ "$(id -u)" -eq 0 ]]
then
  printf 'skip: unreadable-config sub-case (needs a non-root user)\n'
else
  # An unreadable configuration file is a configuration error, before any call
  # to GitHub.
  repo="${work_dir}/unreadable-config"
  fixture_repo "${repo}" "${digest}" "${digest}"
  chmod 000 "${repo}/automation/products.json"
  run_generator "${repo}"
  chmod 644 "${repo}/automation/products.json"
  expect_status 2
  expect_line "automation/products.json cannot be read" "${repo}/report.txt"
  if grep -qF 'Traceback' "${repo}/report.txt"
  then
    fail "the report holds a traceback for an unreadable configuration"
  fi
  if [[ -f "${repo}/calls.log" ]]
  then
    fail "the generator called gh for an unreadable configuration"
  fi
fi

if [[ "$(id -u)" -eq 0 ]]
then
  printf 'skip: apply-copy-fails sub-case (needs a non-root user)\n'
else
  # An apply run whose copy fails midway puts every target back and commits
  # nothing. The first target is written before the second one fails, so only
  # the rollback can leave its bytes unchanged.
  repo="${work_dir}/apply-copy-fails"
  fixture_repo "${repo}" "${digest}" "${digest}"
  cat >"${repo}/automation/products.json" <<'JSON'
{
  "products": [
    {
      "name": "example",
      "repo": "fixture/example",
      "kind": "cask",
      "template": "automation/templates/example.rb",
      "target": "Casks/example.rb",
      "assets": [
        {
          "pattern": "Example-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    },
    {
      "name": "example2",
      "repo": "fixture/example",
      "kind": "cask",
      "template": "automation/templates/example2.rb",
      "target": "Casks/example2.rb",
      "assets": [
        {
          "pattern": "Example-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    }
  ]
}
JSON

  cat >"${repo}/automation/templates/example2.rb" <<'RUBY'
# frozen_string_literal: true

# Generated from automation/templates/example2.rb. Edit the template, not this file.
cask "example2" do
  version "VERSION_PLACEHOLDER"
  sha256 "SHA256_PLACEHOLDER"

  url "https://github.com/fixture/example/releases/download/v#{version}/Example-#{version}.dmg"
  name "Example2"
  desc "Second example cask for the generator test"
  homepage "https://github.com/fixture/example"

  app "Example2.app"
end
RUBY

  write_cask "${repo}" "Example cask for the generator test" "1.2.2" "${old_digest}"
  cat >"${repo}/Casks/example2.rb" <<RUBY
# Generated from automation/templates/example2.rb. Edit the template, not this file.
cask "example2" do
  version "1.2.2"
  sha256 "${old_digest}"

  url "https://github.com/fixture/example/releases/download/v#{version}/Example-#{version}.dmg"
  name "Example2"
  desc "Second example cask for the generator test"
  homepage "https://github.com/fixture/example"

  app "Example2.app"
end
RUBY
  printf '# fixture readme\n' >"${repo}/README.md"
  # The style stub makes the second tap target read-only during the lint, after
  # the mirror copies are staged and before the apply copy writes them.
  cat >"${repo}/bin/brew" <<BREW
#!/usr/bin/env bash
chmod a-w "\${FIXTURE_DIR}/../Casks/example2.rb"
BREW
  chmod +x "${repo}/bin/brew"
  git -C "${repo}" add -A
  git -C "${repo}" commit -q -m "fixture"
  cp "${repo}/Casks/example.rb" "${work_dir}/copyfail-before.rb"
  cp "${repo}/Casks/example2.rb" "${work_dir}/copyfail2-before.rb"
  run_generator "${repo}" --apply
  chmod u+w "${repo}/Casks/example2.rb"
  expect_status 1
  expect_line "ERROR: writing Casks/example2.rb failed" "${repo}/report.txt"
  if grep -qF 'Traceback' "${repo}/report.txt"
  then
    fail "the report holds a traceback for a failed copy"
  fi
  cmp -s "${work_dir}/copyfail-before.rb" "${repo}/Casks/example.rb" ||
    fail "the failed copy left the first target changed"
  cmp -s "${work_dir}/copyfail2-before.rb" "${repo}/Casks/example2.rb" ||
    fail "the failed copy changed the second tap target"
  if [[ "$(git -C "${repo}" log -1 --format=%s)" != "fixture" ]]
  then
    fail "the failed apply run made a commit"
  fi
fi

# An apply run whose git add fails puts the tap back and commits nothing.
repo="${work_dir}/apply-add-fails"
fixture_repo "${repo}" "${digest}" "${digest}"
write_cask "${repo}" "Example cask for the generator test" "1.2.2" "${old_digest}"
printf '# fixture readme\n' >"${repo}/README.md"
git -C "${repo}" add -A
git -C "${repo}" commit -q -m "fixture"
cp "${repo}/Casks/example.rb" "${work_dir}/addfail-before.rb"
: >"${repo}/.git/index.lock"
run_generator "${repo}" --apply
rm -f "${repo}/.git/index.lock"
expect_status 1
expect_line "ERROR: git add failed; the tap was restored and nothing was committed." "${repo}/report.txt"
if grep -qF 'Traceback' "${repo}/report.txt"
then
  fail "the report holds a traceback for a failed git add"
fi
cmp -s "${work_dir}/addfail-before.rb" "${repo}/Casks/example.rb" ||
  fail "the failed git add left the rendered target in the tap"
if [[ -n "$(git -C "${repo}" diff --cached --name-only)" ]]
then
  fail "the failed git add left the index staged"
fi
if [[ "$(git -C "${repo}" log -1 --format=%s)" != "fixture" ]]
then
  fail "the failed apply run made a commit"
fi

# An apply run whose commit fails after a successful git add unstages the
# targets and puts the tap back.
repo="${work_dir}/apply-commit-fails"
fixture_repo "${repo}" "${digest}" "${digest}"
write_cask "${repo}" "Example cask for the generator test" "1.2.2" "${old_digest}"
printf '# fixture readme\n' >"${repo}/README.md"
git -C "${repo}" add -A
git -C "${repo}" commit -q -m "fixture"
cp "${repo}/Casks/example.rb" "${work_dir}/commitfail-before.rb"
git -C "${repo}" config commit.gpgsign true
git -C "${repo}" config gpg.program /bin/false
run_generator "${repo}" --apply
expect_status 1
expect_line "ERROR: git commit failed; the tap was restored and nothing was committed." "${repo}/report.txt"
if grep -qF 'Traceback' "${repo}/report.txt"
then
  fail "the report holds a traceback for a failed commit"
fi
cmp -s "${work_dir}/commitfail-before.rb" "${repo}/Casks/example.rb" ||
  fail "the failed commit left the rendered target in the tap"
if [[ -n "$(git -C "${repo}" diff --cached --name-only)" ]]
then
  fail "the failed commit left the index staged"
fi
if [[ "$(git -C "${repo}" log -1 --format=%s)" != "fixture" ]]
then
  fail "the failed apply run made a commit"
fi

# An apply run refuses a HEAD that is not at origin/main: a workflow started
# from another ref must not publish the commits between main and HEAD.
repo="${work_dir}/apply-refused-nonmain"
origin="${work_dir}/apply-refused-origin.git"
git init -q --bare "${origin}"
fixture_repo "${repo}" "${digest}" "${digest}"
write_cask "${repo}" "Example cask for the generator test" "1.2.2" "${old_digest}"
printf '# fixture readme\n' >"${repo}/README.md"
git -C "${repo}" add -A
git -C "${repo}" commit -q -m "fixture"
git -C "${repo}" remote add origin "${origin}"
git -C "${repo}" push -q origin HEAD:main
printf 'an extra commit\n' >>"${repo}/README.md"
git -C "${repo}" add README.md
git -C "${repo}" commit -q -m "extra"
cp "${repo}/Casks/example.rb" "${work_dir}/nonmain-before.rb"
origin_main_before="$(git --git-dir="${origin}" rev-parse main)"
run_generator "${repo}" --apply
expect_status 1
expect_line "ERROR: HEAD is not at origin/main; refusing to sync from a non-main ref." "${repo}/report.txt"
cmp -s "${work_dir}/nonmain-before.rb" "${repo}/Casks/example.rb" ||
  fail "the refused apply run changed the tap target"
if [[ "$(git --git-dir="${origin}" rev-parse main)" != "${origin_main_before}" ]]
then
  fail "the refused apply run moved origin main"
fi
if [[ "$(git -C "${repo}" log -1 --format=%s)" != "extra" ]]
then
  fail "the refused apply run made a commit"
fi

# A staged rename is a dirty tree even when an untracked file carries the
# literal rename text: the apply run aborts before it writes anything.
repo="${work_dir}/apply-rename-dirty"
fixture_repo "${repo}" "${digest}" "${digest}"
write_cask "${repo}" "Example cask for the generator test" "1.2.2" "${old_digest}"
printf '# fixture readme\n' >"${repo}/README.md"
printf 'zebra content\n' >"${repo}/zebra"
git -C "${repo}" add -A
git -C "${repo}" commit -q -m "fixture"
cp "${repo}/Casks/example.rb" "${work_dir}/rename-before.rb"
git -C "${repo}" mv zebra apple
git -C "${repo}" config core.quotePath false
printf 'lookalike\n' >"${repo}/zebra -> apple"
run_generator "${repo}" --apply
expect_status 1
expect_line "ERROR: the working tree holds changes that this script did not make." "${repo}/report.txt"
if [[ "$(git -C "${repo}" diff --cached --name-only)" != "apple" ]]
then
  fail "the rename is no longer staged"
fi
cmp -s "${work_dir}/rename-before.rb" "${repo}/Casks/example.rb" ||
  fail "the aborted apply run changed the tap target"
if [[ "$(git -C "${repo}" log -1 --format=%s)" != "fixture" ]]
then
  fail "the aborted apply run made a commit"
fi

# A tap target reached through a symlink is refused: the dry run writes
# nothing outside the mirror, least of all over the link destination.
repo="${work_dir}/symlink-escape"
fixture_repo "${repo}" "${digest}" "${digest}"
printf 'sentinel bytes\n' >"${work_dir}/sentinel.txt"
cp "${work_dir}/sentinel.txt" "${work_dir}/sentinel-before.txt"
ln -s "${work_dir}/sentinel.txt" "${repo}/Casks/example.rb"
run_generator "${repo}"
expect_status 1
expect_line "contains a symlink; refusing to write through it" "${repo}/report.txt"
expect_line "Products failed:        1" "${repo}/report.txt"
if grep -qF 'Traceback' "${repo}/report.txt"
then
  fail "the report holds a traceback for a symlinked target"
fi
cmp -s "${work_dir}/sentinel-before.txt" "${work_dir}/sentinel.txt" ||
  fail "the dry run wrote through the symlink"

# The same refusal applies to a symlink that appears before the apply copy.
repo="${work_dir}/apply-symlink"
fixture_repo "${repo}" "${digest}" "${digest}"
printf 'sentinel bytes\n' >"${work_dir}/apply-sentinel.txt"
cp "${work_dir}/apply-sentinel.txt" "${work_dir}/apply-sentinel-before.txt"
printf '# fixture readme\n' >"${repo}/README.md"
cat >"${repo}/bin/brew" <<BREW
#!/usr/bin/env bash
ln -sfn "${work_dir}/apply-sentinel.txt" "\${FIXTURE_DIR}/../Casks/example.rb"
BREW
chmod +x "${repo}/bin/brew"
git -C "${repo}" add -A
git -C "${repo}" commit -q -m "fixture"
run_generator "${repo}" --apply
expect_status 1
expect_line "ERROR: Casks/example.rb contains a symlink; refusing to write through it." "${repo}/report.txt"
cmp -s "${work_dir}/apply-sentinel-before.txt" "${work_dir}/apply-sentinel.txt" ||
  fail "the apply run wrote through the symlink"
if [[ "$(git -C "${repo}" log -1 --format=%s)" != "fixture" ]]
then
  fail "the aborted apply run made a commit"
fi

# A FIFO anywhere in the tap does not abort the mirror copy: special files
# are skipped and the dry run completes.
repo="${work_dir}/fifo-ignored"
fixture_repo "${repo}" "${digest}" "${digest}"
mkfifo "${repo}/automation/pipe"
run_generator "${repo}"
expect_status 0
expect_line "Rendered file: new, the tap has no Casks/example.rb yet" "${repo}/report.txt"
expect_line "Rendered files changed: 1" "${repo}/report.txt"
expect_line "Dry run finished. Nothing was written to the tap." "${repo}/report.txt"
if grep -qF 'Traceback' "${repo}/report.txt"
then
  fail "the report holds a traceback for a FIFO in the tap"
fi

# A FIFO at a write target aborts the apply run before any write, guarded by
# a timeout so a regression cannot hang the suite.
repo="${work_dir}/apply-fifo"
fixture_repo "${repo}" "${digest}" "${digest}"
printf '# fixture readme\n' >"${repo}/README.md"
git -C "${repo}" add -A
git -C "${repo}" commit -q -m "fixture"
mkfifo "${repo}/Casks/example.rb"
if command -v timeout >/dev/null 2>&1
then
  status=0
  (
    cd "${repo}"
    FIXTURE_DIR="${repo}/fixture" \
      FIXTURE_CALL_LOG="${repo}/calls.log" \
      PATH="${repo}/bin:${PATH}" \
      timeout 10 automation/sync-tap.sh --apply
  ) >"${repo}/report.txt" 2>&1 || status=$?
  expect_status 1
  expect_line "ERROR: Casks/example.rb is not a regular file; refusing to overwrite it." "${repo}/report.txt"
  if grep -qF 'Traceback' "${repo}/report.txt"
  then
    fail "the report holds a traceback for a FIFO target"
  fi
  if [[ ! -p "${repo}/Casks/example.rb" ]]
  then
    fail "the FIFO target was replaced"
  fi
  if [[ "$(git -C "${repo}" log -1 --format=%s)" != "fixture" ]]
  then
    fail "the aborted apply run made a commit"
  fi
else
  printf 'skip: apply-fifo sub-case (needs timeout)\n'
fi

# Caller-exported GIT_DIR and GIT_INDEX_FILE must not redirect the apply run:
# discovery, status and writes all use the fixture repository.
repo="${work_dir}/apply-git-env"
origin="${work_dir}/apply-git-env-origin.git"
git init -q --bare "${origin}"
fixture_repo "${repo}" "${digest}" "${digest}"
write_cask "${repo}" "Example cask for the generator test" "1.2.2" "${old_digest}"
printf '# fixture readme\n' >"${repo}/README.md"
git -C "${repo}" add -A
git -C "${repo}" commit -q -m "fixture"
git -C "${repo}" remote add origin "${origin}"
export GIT_DIR="${work_dir}/bogus-git-dir"
export GIT_INDEX_FILE="${work_dir}/bogus-index"
run_generator "${repo}" --apply
unset GIT_DIR GIT_INDEX_FILE
expect_status 0
expect_line "The tap is up to date and the commit was pushed to origin main." "${repo}/report.txt"
if [[ "$(git -C "${repo}" log -1 --format=%s)" != "chore(tap): sync casks to the latest upstream releases" ]]
then
  fail "the apply run did not make the expected commit"
fi
origin_file="$(git --git-dir="${origin}" show main:Casks/example.rb)"
if ! grep -qF 'version "1.2.3"' <<<"${origin_file}"
then
  fail "origin main does not hold the updated target"
fi

# A configuration that is not valid is rejected before any network call: a
# wrong kind and a duplicated target both name the product in the report.
repo="${work_dir}/invalid"
fixture_repo "${repo}" "${digest}" "${digest}"
cat >"${repo}/automation/products.json" <<'JSON'
{
  "products": [
    {
      "name": "one",
      "repo": "fixture/one",
      "kind": "tap",
      "template": "automation/templates/example.rb",
      "target": "Casks/example.rb",
      "assets": [
        {
          "pattern": "One-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    },
    {
      "name": "two",
      "repo": "fixture/two",
      "kind": "cask",
      "template": "automation/templates/example.rb",
      "target": "Casks/example.rb",
      "assets": [
        {
          "pattern": "Two-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    },
    {
      "name": "bad/name",
      "repo": "fixture/bad",
      "kind": "cask",
      "template": "automation/templates/example.rb",
      "target": "Casks/bad.rb",
      "assets": [
        {
          "pattern": "Bad-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    }
  ]
}
JSON
run_generator "${repo}"
expect_status 2
expect_line "the kind 'tap' is not one of cask or formula" "${repo}/report.txt"
expect_line "the target Casks/example.rb is used by more than one product" "${repo}/report.txt"
expect_line "must match [a-z0-9][a-z0-9-]*" "${repo}/report.txt"
if [[ -f "${repo}/calls.log" ]]
then
  fail "the generator called gh for an invalid configuration"
fi

# Two targets that canonicalise to the same path are duplicates, rejected
# before any network call.
repo="${work_dir}/duplicate-dotpath"
fixture_repo "${repo}" "${digest}" "${digest}"
cat >"${repo}/automation/products.json" <<'JSON'
{
  "products": [
    {
      "name": "one",
      "repo": "fixture/one",
      "kind": "cask",
      "template": "automation/templates/example.rb",
      "target": "Casks/example.rb",
      "assets": [
        {
          "pattern": "One-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    },
    {
      "name": "two",
      "repo": "fixture/two",
      "kind": "cask",
      "template": "automation/templates/example.rb",
      "target": "./Casks/example.rb",
      "assets": [
        {
          "pattern": "Two-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    }
  ]
}
JSON
run_generator "${repo}"
expect_status 2
expect_line "the target Casks/example.rb is used by more than one product" "${repo}/report.txt"
if [[ -f "${repo}/calls.log" ]]
then
  fail "the generator called gh for a duplicated canonical target"
fi

# Targets outside the plain character set are rejected before any network
# call: a non-ASCII name is quoted by git porcelain, and a backslash would
# stage as a literal file name.
repo="${work_dir}/bad-target-charset"
fixture_repo "${repo}" "${digest}" "${digest}"
cat >"${repo}/automation/products.json" <<'JSON'
{
  "products": [
    {
      "name": "one",
      "repo": "fixture/one",
      "kind": "cask",
      "template": "automation/templates/example.rb",
      "target": "Casks/café.rb",
      "assets": [
        {
          "pattern": "One-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    },
    {
      "name": "two",
      "repo": "fixture/two",
      "kind": "cask",
      "template": "automation/templates/example.rb",
      "target": "Casks\\example.rb",
      "assets": [
        {
          "pattern": "Two-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    },
    {
      "name": "three",
      "repo": "fixture/three",
      "kind": "cask",
      "template": "automation/templates/example.rb",
      "target": "Casks/example.rb\n",
      "assets": [
        {
          "pattern": "Three-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    },
    {
      "name": "four",
      "repo": "fixture/four",
      "kind": "cask",
      "template": "automation/templates/example.rb",
      "target": "--help",
      "assets": [
        {
          "pattern": "Four-{version}.dmg",
          "placeholder": "SHA256_PLACEHOLDER"
        }
      ]
    }
  ]
}
JSON
run_generator "${repo}"
expect_status 2
expect_line "the target Casks/café.rb must be a relative path inside the tap" "${repo}/report.txt"
expect_line 'the target Casks\example.rb must be a relative path inside the tap' "${repo}/report.txt"
expect_line "the target --help must be a relative path inside the tap" "${repo}/report.txt"
target_errors="$(grep -cF 'must be a relative path inside the tap' "${repo}/report.txt")"
if [[ "${target_errors}" -ne 4 ]]
then
  fail "expected four target errors in the report, found ${target_errors}"
fi
if [[ -f "${repo}/calls.log" ]]
then
  fail "the generator called gh for a target outside the character set"
fi

# An empty --product value is a usage error, not an unfiltered run.
repo="${work_dir}/empty-product"
fixture_repo "${repo}" "${digest}" "${digest}"
run_generator "${repo}" --product ''
expect_status 2
expect_line "The --product option needs the name of a product." "${repo}/report.txt"
if [[ -f "${repo}/calls.log" ]]
then
  fail "the generator called gh for an empty --product value"
fi

printf 'ok: the generator report matches the fixture expectations\n'

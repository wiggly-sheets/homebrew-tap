#!/usr/bin/env bash
#
# Regenerate the casks and formulae of this tap from the upstream releases.
#
# The files in this tap are output. They are never edited by hand. This wrapper
# keeps the entry point that the daily job, the documentation and the tap's own
# automation call. The generator itself is automation/sync_tap.py.
#
# Usage:
#   automation/sync-tap.sh --dry-run                  Resolve, cross-check and lint. Writes nothing.
#   automation/sync-tap.sh --dry-run --product fluor  Do the same for one product only.
#   automation/sync-tap.sh --apply                    Do the same, then write, commit and push to main.
#
# A product that fails is skipped. Its file is never written, the other
# products still sync and the run ends with a non-zero exit code.
#
# It needs gh (authenticated), python3 (>= 3.11), ruby, git and brew.

set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec python3 "${script_dir}/sync_tap.py" "$@"

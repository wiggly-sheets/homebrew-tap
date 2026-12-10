#!/usr/bin/env python3
"""Regenerate the casks and formulae of this tap from the upstream releases.

The generator is called through automation/sync-tap.sh, which documents the
options and the behaviour. The files in this tap are output: they are never
edited by hand.

It needs gh (authenticated), python3, ruby, git and brew.
"""

from __future__ import annotations

import difflib
import json
import os
import posixpath
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import time
from collections import Counter
from dataclasses import dataclass
from enum import Enum
from pathlib import Path

PRODUCTS_FILE = "automation/products.json"
MARKER_PREFIX = "# Generated from "
DEFAULT_VERSION_PLACEHOLDER = "VERSION_PLACEHOLDER"
DEFAULT_SIDECAR = "checksums.txt"
KINDS = ("cask", "formula")
COPS = {"cask": "Cask,Homebrew", "formula": "Cask,Homebrew,FormulaAudit"}
REQUIRED_FIELDS = ("name", "repo", "kind", "template", "target", "assets")
TOKEN_RE = re.compile(r"^[A-Za-z0-9_]+\Z")
NAME_RE = re.compile(r"^[a-z0-9][a-z0-9-]*\Z")
TARGET_RE = re.compile(r"^[A-Za-z0-9._/-]+\Z")
SHA256_RE = re.compile(r"^sha256:[0-9a-f]{64}\Z")
QUOTED_DIGEST_RE = re.compile(r'"([0-9a-fA-F]{64})"')
VERSION_RE = re.compile(r'^\s*version\s+"([^"]+)"', re.MULTILINE)
DOWNLOAD_VERSION_RE = re.compile(r"/download/v([^/]+)/")

# sync-tap.sh is the documented entry point, so the hardcoded name is intentional.
USAGE = """Usage: sync-tap.sh [--dry-run | --apply] [--product <name>]

  --dry-run  Resolve every product, cross-check the digests against the
             upstream checksum files and lint the rendered files. Nothing is
             written to the tap. This is the default.
  --apply    Do the same, then write the rendered files into the tap, commit
             them and push the commit to the main branch of origin.
  --product  Restrict the run to one product from the configuration. It works
             with either mode.

A product that fails is skipped. Its file is never written, the other
products still sync and the run ends with a non-zero exit code."""

REPO_ROOT = Path(".")


@dataclass(frozen=True)
class Asset:
    pattern: str
    placeholder: str


@dataclass(frozen=True)
class Product:
    name: str
    repo: str
    kind: str
    template: str
    target: str
    version_placeholder: str
    sidecar: str
    assets: tuple[Asset, ...]

    def placeholders(self) -> tuple[str, ...]:
        return (self.version_placeholder, *(asset.placeholder for asset in self.assets))


@dataclass(frozen=True)
class Outcome:
    ok: bool
    changed: bool = False
    version: str = ""


class ConfigError(Exception):
    def __init__(self, errors):
        super().__init__("the configuration is invalid")
        self.errors = errors


class GhError(Exception):
    pass


class Classification(Enum):
    IDENTICAL = "identical"
    MARKER_ONLY = "marker-only"
    OLD_RENDER = "old-render"
    NEW = "new"
    HAND_EDIT = "hand-edit"


def load_products(config_path, root):
    try:
        config = json.loads(config_path.read_text(encoding="utf-8"))
    except OSError as error:
        raise ConfigError([f"{config_path} cannot be read: {error}"]) from error
    except (json.JSONDecodeError, UnicodeDecodeError) as error:
        raise ConfigError([f"{config_path} is not valid JSON: {error}"]) from error
    entries = config.get("products") if isinstance(config, dict) else None
    if not isinstance(entries, list) or not entries:
        raise ConfigError([f'{config_path} does not hold a non-empty "products" list.'])
    errors = []
    products = []
    names = set()
    targets = set()
    for index, entry in enumerate(entries):
        product = build_product(entry, index, config_path, errors)
        if product is None:
            continue
        if product.name in names:
            errors.append(f"{config_path}: the name {product.name} is used by more than one product.")
        if product.target in targets:
            errors.append(f"{config_path}: the target {product.target} is used by more than one product.")
        names.add(product.name)
        targets.add(product.target)
        errors.extend(check_product(product, config_path, root))
        products.append(product)
    if errors:
        raise ConfigError(errors)
    return products


def build_product(entry, index, config_path, errors):
    where = f"{config_path}: product {index + 1}"
    if not isinstance(entry, dict):
        errors.append(f"{where} is not an object.")
        return None
    missing = [field for field in REQUIRED_FIELDS if field not in entry]
    if missing:
        errors.append(f"{where} is missing {', '.join(missing)}.")
        return None
    assets = entry["assets"]
    if not isinstance(assets, list) or not assets:
        errors.append(f"{where} ({entry['name']}) has no assets.")
        return None
    built = []
    for asset_index, asset in enumerate(assets):
        if not isinstance(asset, dict) or "pattern" not in asset or "placeholder" not in asset:
            errors.append(f"{where} ({entry['name']}), asset {asset_index + 1}: needs a pattern and a placeholder.")
            return None
        built.append(Asset(str(asset["pattern"]), str(asset["placeholder"])))
    return Product(
        name=str(entry["name"]),
        repo=str(entry["repo"]),
        kind=str(entry["kind"]),
        template=str(entry["template"]),
        target=posixpath.normpath(str(entry["target"])),
        version_placeholder=str(entry.get("version_placeholder", DEFAULT_VERSION_PLACEHOLDER)),
        sidecar=str(entry.get("sidecar", DEFAULT_SIDECAR)),
        assets=tuple(built),
    )


def check_product(product, config_path, root):
    where = f"{config_path}: product {product.name}"
    errors = []
    if product.kind not in KINDS:
        errors.append(f"{where}: the kind '{product.kind}' is not one of cask or formula.")
    if not NAME_RE.match(product.name):
        errors.append(f"{config_path}: the product name '{product.name}' must match [a-z0-9][a-z0-9-]*.")
    canonical = product.target
    if (
        not canonical
        or canonical == "."
        or canonical.startswith("/")
        or canonical == ".."
        or canonical.startswith("../")
        or canonical.startswith("-")
        or not TARGET_RE.match(canonical)
    ):
        errors.append(f"{where}: the target {product.target} must be a relative path inside the tap.")
    tokens = product.placeholders()
    for token in tokens:
        if not TOKEN_RE.match(token):
            errors.append(f"{where}: the placeholder {token} must be a plain token.")
    for position, token in enumerate(tokens):
        for other in tokens[position + 1:]:
            if token in other or other in token:
                errors.append(f"{where}: the placeholders {token} and {other} overlap.")
    template = root / product.template
    if not template.is_file():
        errors.append(f"{where}: the template {product.template} does not exist.")
        return errors
    try:
        text = template.read_text(encoding="utf-8")
    except (UnicodeDecodeError, OSError) as error:
        errors.append(f"{where}: the template {product.template} cannot be read: {error}.")
        return errors
    for token in tokens:
        if token not in text:
            errors.append(f"{where}: the template {product.template} does not contain the placeholder {token}.")
    return errors


def gh_call(arguments, endpoint, download=False):
    action = "download of" if download else "request to"
    for attempt in range(1, 5):
        try:
            result = subprocess.run(["gh", *arguments], check=False, capture_output=True)
        except FileNotFoundError as error:
            print(f"  The {action} {endpoint} failed. gh is not installed.", file=sys.stderr)
            raise GhError(endpoint) from error
        if result.returncode == 0:
            return result.stdout
        if attempt < 4:
            print(f"  The {action} {endpoint} failed, retrying ({attempt} of 4).", file=sys.stderr)
            time.sleep(2 * attempt)
    print(f"  The {action} {endpoint} failed.", file=sys.stderr)
    for line in result.stderr.decode("utf-8", "replace").splitlines():
        print(f"    {line}", file=sys.stderr)
    raise GhError(endpoint)


def fetch_release(product):
    endpoint = f"repos/{product.repo}/releases/latest"
    fields = ".tag_name, (.assets[] | [.name, .digest, (.id | tostring)] | @tsv)"
    body = gh_call(["api", endpoint, "--jq", fields], endpoint).decode("utf-8", "replace")
    lines = body.splitlines()
    if not lines:
        raise GhError(endpoint)
    release_assets = {}
    for line in lines[1:]:
        values = line.split("\t")
        if len(values) == 3:
            release_assets[values[0]] = (values[1], values[2])
    return lines[0].strip(), release_assets


def sidecar_digest(path, wanted):
    # A filename with spaces cannot be parsed back out of this space-separated
    # format; that limit is inherent to the format, not to this parser.
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        values = line.split()
        if not values:
            continue
        filename = values[-1].lstrip("*").rsplit("/", 1)[-1]
        if filename == wanted:
            return values[0]
    return ""


def strip_preamble(text):
    lines = text.splitlines(keepends=True)
    index = 0
    while index < len(lines):
        line = lines[index].rstrip("\r\n")
        if line == "# frozen_string_literal: true" or line.startswith("# rubocop:") or not line.strip():
            index += 1
            continue
        break
    return "".join(lines[index:])


def render(product, template_text, version, digests):
    # Substitution is by construction, so no version count or word boundary
    # check is needed: the leftover token check below covers a template token
    # that the configuration does not name.
    output = strip_preamble(template_text).replace(product.version_placeholder, version)
    for asset, digest in zip(product.assets, digests):
        output = output.replace(asset.placeholder, digest)
    return output


def has_marker(text):
    return text.split("\n", 1)[0].startswith(MARKER_PREFIX)


def strip_marker(text):
    if not has_marker(text):
        return text
    return text.split("\n", 1)[1] if "\n" in text else ""


def quoted_digests(text):
    # Only a sha256 line, or the intel continuation line of a dual-asset cask,
    # may carry a machine-written digest.
    found = []
    for line in text.splitlines():
        if "sha256" in line or line.strip().startswith("intel:"):
            found.extend(digest.lower() for digest in QUOTED_DIGEST_RE.findall(line))
    return found


def tap_version_of(text):
    match = VERSION_RE.search(text)
    if match:
        return match.group(1)
    match = DOWNLOAD_VERSION_RE.search(text)
    return match.group(1) if match else ""


def classify(product, rendered, tap_text, template_text):
    if tap_text is None:
        return Classification.NEW, ""
    if tap_text == rendered:
        return Classification.IDENTICAL, ""
    if strip_marker(tap_text) == strip_marker(rendered):
        return Classification.MARKER_ONLY, ""
    # A generated file from an older release differs from the new render only
    # in the version and the digests. Re-render with the values in the tap: a
    # byte match proves that the tap file is still generated output.
    tap_version = tap_version_of(tap_text)
    tap_digests = quoted_digests(tap_text)
    if tap_version and len(tap_digests) == len(product.assets):
        if strip_marker(render(product, template_text, tap_version, tap_digests)) == strip_marker(tap_text):
            return Classification.OLD_RENDER, tap_version
    return Classification.HAND_EDIT, ""


def print_diff(label, before_text, after_text, before_label="current tap file"):
    print("  Diff against the current tap file:")
    for line in difflib.unified_diff(
        before_text.splitlines(keepends=True),
        after_text.splitlines(keepends=True),
        fromfile=f"{label} ({before_label})",
        tofile=f"{label} (rendered)",
    ):
        print(f"    {line.rstrip(chr(10))}")


def print_indented(text):
    for line in text.splitlines():
        print(f"    {line}")


def lint(product, mirror):
    staged = mirror / product.target
    syntax = subprocess.run(["ruby", "-c", str(staged)], check=False, capture_output=True, text=True)
    if syntax.returncode != 0:
        print("  Ruby syntax: FAILED")
        print_indented(syntax.stdout + syntax.stderr)
        return False
    print("  Ruby syntax: ok")
    cops = COPS[product.kind]
    environment = dict(os.environ, HOMEBREW_NO_AUTO_UPDATE="1")
    style = subprocess.run(
        ["brew", "style", "--only-cops", cops, product.target],
        cwd=mirror,
        check=False,
        capture_output=True,
        text=True,
        env=environment,
    )
    if style.returncode != 0:
        print(f"  brew style ({cops}): FAILED")
        print_indented(style.stdout + style.stderr)
        return False
    print(f"  brew style ({cops}): no offenses")
    return True


def sync_product(product, work_dir, mirror, counter):
    print(f"\nProduct: {product.name}")
    print(f"  Upstream repository: {product.repo}")
    print(f"  Template:            {product.template}")
    print(f"  Target:              {product.target}")

    try:
        tag, release_assets = fetch_release(product)
    except GhError:
        print("  Result: FAILED, the latest release could not be read.")
        return Outcome(ok=False)
    version = tag[1:] if tag.startswith("v") else tag
    print(f"  Latest release tag:  {tag}")
    print(f"  Version:             {version}")

    ok = True
    resolved = []
    for asset in product.assets:
        filename = asset.pattern.replace("{version}", version)
        entry = release_assets.get(filename)
        if entry is None:
            print(f"  Asset {filename}: FAILED, the release does not contain this file.")
            resolved.append((filename, ""))
            ok = False
            continue
        if not SHA256_RE.match(entry[0]):
            print(f"  Asset {filename}: FAILED, GitHub reports no sha256 digest for it.")
            resolved.append((filename, ""))
            ok = False
            continue
        digest = entry[0][len("sha256:"):]
        resolved.append((filename, digest))
        print(f"  Asset {filename}")
        print(f"    Digest from the GitHub API: {digest}")

    sidecar_filename = product.sidecar.replace("{version}", version)
    sidecar_entry = release_assets.get(sidecar_filename)
    if sidecar_entry is None:
        print(f"  Sidecar {sidecar_filename}: FAILED, the release does not contain this checksum file.")
        ok = False
    else:
        sidecar_path = work_dir / f"sidecar-{product.name}"
        endpoint = f"repos/{product.repo}/releases/assets/{sidecar_entry[1]}"
        try:
            body = gh_call(["api", endpoint, "-H", "Accept: application/octet-stream"], endpoint, download=True)
        except GhError:
            print(f"  Sidecar {sidecar_filename}: FAILED, the checksum file could not be downloaded.")
            ok = False
        else:
            sidecar_path.write_bytes(body)
            print(f"  Sidecar {sidecar_filename}")
            for filename, digest in resolved:
                if not digest:
                    continue
                recorded = sidecar_digest(sidecar_path, filename)
                if not recorded:
                    print(f"    {filename}: FAILED, the checksum file has no line for this file.")
                    ok = False
                elif recorded != digest:
                    print(
                        f"    {filename}: FAILED, the checksum file says {recorded} "
                        f"and the GitHub API says {digest}."
                    )
                    ok = False
                else:
                    print(f"    {filename}: the checksum file agrees ({recorded})")
                    counter[0] += 1

    if not ok:
        print("  Result: FAILED, nothing was written for this product.")
        return Outcome(ok=False)

    template_text = (REPO_ROOT / product.template).read_text(encoding="utf-8")
    rendered = render(product, template_text, version, [digest for _, digest in resolved])

    if any(token in rendered for token in product.placeholders()) or "PLACEHOLDER" in rendered:
        print("  Result: FAILED, the rendered file still contains a placeholder.")
        return Outcome(ok=False)

    expected = {digest for _, digest in resolved}
    found = quoted_digests(rendered)
    stray = sorted(set(found) - expected)
    if stray:
        print(f"  Result: FAILED, the rendered file holds the checksum {stray[0]}, which the release does not report.")
        return Outcome(ok=False)
    expected_digests = [digest for _, digest in resolved]
    if found != expected_digests:
        missing = sorted((Counter(expected_digests) - Counter(found)).elements())
        excess = sorted((Counter(found) - Counter(expected_digests)).elements())
        if missing:
            detail = f"the checksum {missing[0]} did not reach the rendered file."
        elif excess:
            detail = f"the rendered file holds the extra checksum {excess[0]}."
        else:
            position = next(
                index for index, pair in enumerate(zip(found, expected_digests)) if pair[0] != pair[1]
            )
            detail = (
                f"the checksum at position {position + 1} is {found[position]}, "
                f"expected {expected_digests[position]}."
            )
        print(f"  Result: FAILED, {detail}")
        return Outcome(ok=False)

    if has_symlink_component(mirror, product.target):
        print(f"  Result: FAILED, the target {product.target} contains a symlink; refusing to write through it.")
        return Outcome(ok=False)

    staged = mirror / product.target
    staged.parent.mkdir(parents=True, exist_ok=True)
    staged.write_text(rendered, encoding="utf-8")

    tap_path = REPO_ROOT / product.target
    tap_text = tap_path.read_text(encoding="utf-8", errors="replace") if tap_path.is_file() else None
    classification, tap_version = classify(product, rendered, tap_text, template_text)
    if classification is Classification.IDENTICAL:
        print("  Rendered file: identical to the tap file")
    elif classification is Classification.MARKER_ONLY:
        print("  Rendered file: differs from the tap only by the generated marker")
        if has_marker(tap_text):
            print("  The next write updates the marker line in the tap file.")
        else:
            print("  The next write adds the marker line to the tap file.")
        print_diff(product.target, tap_text, rendered)
    elif classification is Classification.OLD_RENDER:
        print(f"  Rendered file: generated for version {tap_version}, the new release updates it")
        print_diff(product.target, tap_text, rendered)
    elif classification is Classification.NEW:
        print(f"  Rendered file: new, the tap has no {product.target} yet")
        print("  The tap file is missing, so it will be created.")
        print_diff(product.target, "", rendered, before_label="no tap file yet")
    else:
        print("  Rendered file: differs from the tap in more than the marker")
        print_diff(product.target, tap_text, rendered)
        print("  Result: FAILED, the tap file and the template differ in more than the marker, so nothing was written.")
        print(
            "  A change of the template reaches the tap when the tap file is deleted "
            "and the next run writes it again."
        )
        return Outcome(ok=False)

    if not lint(product, mirror):
        print("  Result: FAILED, the lint reported offenses.")
        return Outcome(ok=False)

    print("  Result: ok")
    return Outcome(
        ok=True,
        changed=classification is not Classification.IDENTICAL,
        version=version,
    )


GIT_ENV_STRIP = (
    "GIT_COMMON_DIR",
    "GIT_DIR",
    "GIT_INDEX_FILE",
    "GIT_NAMESPACE",
    "GIT_OBJECT_DIRECTORY",
    "GIT_PREFIX",
    "GIT_WORK_TREE",
)


def git_env():
    # A caller-exported GIT_* variable must not redirect discovery, status or
    # writes to another repository or index.
    return {key: value for key, value in os.environ.items() if key not in GIT_ENV_STRIP}


def git(*arguments, capture=True):
    return subprocess.run(
        ["git", *arguments], cwd=REPO_ROOT, check=False, capture_output=capture, text=True, env=git_env()
    )


def status_snapshot():
    states = {}
    fields = git("status", "--porcelain=v1", "-z", "--untracked-files=all").stdout.split("\0")
    index = 0
    while index < len(fields):
        entry = fields[index]
        index += 1
        if len(entry) < 4:
            continue
        state, path = entry[:2], entry[3:]
        if "R" in state or "C" in state:
            index += 1
        states[path] = state
    return states


def has_symlink_component(base, relative):
    current = base
    for part in Path(relative).parts:
        current = current / part
        if current.is_symlink():
            return True
    return False


def rollback(targets, saved):
    # Restore the exact bytes the file held before the copy, or remove a file
    # the copy created. Best effort per target: a failed restore never raises,
    # and targets that were never copied are left alone.
    for target in targets:
        if target not in saved:
            continue
        path = REPO_ROOT / target
        try:
            if saved[target] is None:
                path.unlink(missing_ok=True)
            else:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(saved[target])
        except OSError:
            continue


def apply_changes(work_dir, changed_products, skipped, failed):
    mirror = work_dir / "tap"
    targets = [target for _, _, target in changed_products]

    before = status_snapshot()
    dirty = sorted(path for path, state in before.items() if not state.startswith("??"))
    if dirty:
        for path in dirty:
            print(f"ERROR: {path} is modified in the working tree.", file=sys.stderr)
        print("ERROR: the working tree holds changes that this script did not make.", file=sys.stderr)
        return 1

    for target in targets:
        if has_symlink_component(REPO_ROOT, target):
            print(f"ERROR: {target} contains a symlink; refusing to write through it.", file=sys.stderr)
            return 1

    for target in targets:
        try:
            mode = (REPO_ROOT / target).lstat().st_mode
        except FileNotFoundError:
            continue
        if not stat.S_ISREG(mode):
            print(f"ERROR: {target} is not a regular file; refusing to overwrite it.", file=sys.stderr)
            return 1

    # An untracked file at a write target is not ours to overwrite.
    for target in targets:
        if before.get(target) == "??":
            print(f"ERROR: {target} exists untracked; refusing to overwrite it.", file=sys.stderr)
            return 1

    subprocess.run(["git", "fetch", "origin", "main"], cwd=REPO_ROOT, check=False, capture_output=True, env=git_env())
    if git("rev-parse", "--verify", "--quiet", "origin/main").returncode == 0:
        if git("rev-parse", "HEAD").stdout.strip() != git("rev-parse", "origin/main").stdout.strip():
            print("ERROR: HEAD is not at origin/main; refusing to sync from a non-main ref.", file=sys.stderr)
            return 1

    saved = {}
    try:
        for target in targets:
            path = REPO_ROOT / target
            saved[target] = path.read_bytes() if path.is_file() else None
        for target in targets:
            destination = REPO_ROOT / target
            destination.parent.mkdir(parents=True, exist_ok=True)
            destination.write_bytes((mirror / target).read_bytes())
    except OSError as error:
        rollback(targets, saved)
        print(
            f"ERROR: writing {target} failed ({type(error).__name__}: {error}); "
            "the tap was put back as it was and nothing was committed.",
            file=sys.stderr,
        )
        return 1

    after = status_snapshot()
    delta = {path for path, state in after.items() if before.get(path) != state}
    if delta != set(targets):
        rollback(targets, saved)
        for path in sorted(delta - set(targets)):
            print(f"ERROR: {path} changed but it is not a configured target.", file=sys.stderr)
        for path in sorted(set(targets) - delta):
            print(f"ERROR: {path} was written but the working tree does not show it.", file=sys.stderr)
        print("ERROR: the tap was restored, because the write set did not match the working tree.", file=sys.stderr)
        return 1

    def reset_and_restore(step, error=None):
        git("reset", "-q", "--", *targets)
        rollback(targets, saved)
        detail = f" ({type(error).__name__}: {error})" if error else ""
        print(f"ERROR: {step} failed{detail}; the tap was restored and nothing was committed.", file=sys.stderr)

    if git("add", "--", *targets).returncode != 0:
        reset_and_restore("git add")
        return 1
    if git("diff", "--cached", "--quiet").returncode == 0:
        print("\nNo changes: the written files are already in the tap, so there was nothing to commit.")
        return 1 if failed else 0

    message = [
        "chore(tap): sync casks to the latest upstream releases",
        "",
        *(f"{name}: updated to {version}" for name, version, _ in changed_products),
    ]
    if skipped:
        message += ["", "Skipped and left out of this commit:", *(f"- {name}" for name in skipped)]
    message_file = work_dir / "commit-message.txt"
    try:
        message_file.write_text("\n".join(message) + "\n", encoding="utf-8")
    except OSError as error:
        reset_and_restore("writing the commit message", error)
        return 1

    # A fresh machine has no git identity, and the commit would fail without
    # one. An identity that the repository already has is never changed.
    if not git("config", "user.name").stdout.strip():
        git("config", "user.name", "github-actions[bot]")
    if not git("config", "user.email").stdout.strip():
        git("config", "user.email", "41898282+github-actions[bot]@users.noreply.github.com")

    try:
        committed = subprocess.run(
            ["git", "commit", "--file", str(message_file)], cwd=REPO_ROOT, check=False, env=git_env()
        ).returncode == 0
    except OSError as error:
        reset_and_restore("git commit", error)
        return 1
    if not committed:
        reset_and_restore("git commit")
        return 1

    subprocess.run(["git", "fetch", "origin", "main"], cwd=REPO_ROOT, check=False, capture_output=True, env=git_env())
    if git("rev-parse", "--verify", "--quiet", "origin/main").returncode == 0:
        if git("merge-base", "--is-ancestor", "origin/main", "HEAD").returncode != 0:
            print("ERROR: the push to main would not be a fast forward.", file=sys.stderr)
            return 1
    pushed = subprocess.run(
        ["git", "push", "origin", "HEAD:main"], cwd=REPO_ROOT, check=False, env=git_env()
    )
    if pushed.returncode != 0:
        return 1

    if failed:
        print("\nThe products that synced were written, committed and pushed to origin main.")
        print("The skipped products were left out of this commit.")
        return 1
    print("\nThe tap is up to date and the commit was pushed to origin main.")
    return 0


def mirror_ignore(directory, names):
    ignored = []
    for name in names:
        if name == ".git":
            ignored.append(name)
            continue
        try:
            mode = os.lstat(Path(directory, name)).st_mode
        except OSError:
            ignored.append(name)
            continue
        if not (stat.S_ISREG(mode) or stat.S_ISDIR(mode) or stat.S_ISLNK(mode)):
            ignored.append(name)
    return ignored


def main(argv):
    global REPO_ROOT
    mode = "dry-run"
    product_filter = None
    arguments = list(argv)
    while arguments:
        argument = arguments.pop(0)
        if argument in ("--dry-run", "--apply"):
            mode = argument[2:]
        elif argument == "--product":
            if not arguments:
                print("The --product option needs the name of a product.\n", file=sys.stderr)
                print(USAGE, file=sys.stderr)
                return 2
            product_filter = arguments.pop(0)
            if not product_filter:
                print("The --product option needs the name of a product.\n", file=sys.stderr)
                print(USAGE, file=sys.stderr)
                return 2
        elif argument in ("-h", "--help"):
            print(USAGE)
            return 0
        else:
            print(f"Unknown option: {argument}\n", file=sys.stderr)
            print(USAGE, file=sys.stderr)
            return 2

    top_level = subprocess.run(
        ["git", "rev-parse", "--show-toplevel"], check=False, capture_output=True, text=True, env=git_env()
    )
    if top_level.returncode != 0:
        sys.stderr.write(top_level.stderr)
        return 1
    REPO_ROOT = Path(top_level.stdout.strip())
    os.chdir(REPO_ROOT)

    config_path = Path(PRODUCTS_FILE)
    if not config_path.is_file():
        print(f"ERROR: {PRODUCTS_FILE} does not exist.", file=sys.stderr)
        return 2
    try:
        products = load_products(config_path, REPO_ROOT)
    except ConfigError as error:
        for message in error.errors:
            print(f"ERROR: {message}", file=sys.stderr)
        return 2

    if product_filter is not None:
        names = [product.name for product in products]
        if product_filter not in names:
            print(f"ERROR: {product_filter} is not a product in {PRODUCTS_FILE}.", file=sys.stderr)
            print("Known products:", file=sys.stderr)
            for name in names:
                print(f"  {name}", file=sys.stderr)
            return 2
        products = [product for product in products if product.name == product_filter]

    print("Tap sync report")
    print("===============")
    print()
    print(f"Repository: {REPO_ROOT}")
    print(f"Mode:       {mode}")
    print(f"Products:   {PRODUCTS_FILE}")
    print()
    if product_filter is not None:
        print(f"Product:    {product_filter}")
        print()

    with tempfile.TemporaryDirectory() as temporary:
        work_dir = Path(temporary)
        mirror = work_dir / "tap"
        try:
            shutil.copytree(REPO_ROOT, mirror, ignore=mirror_ignore, symlinks=True)
        except (shutil.Error, OSError) as error:
            print(f"ERROR: copying the tap into the mirror failed: {error}", file=sys.stderr)
            return 1

        cross_checks = 0
        changed_products = []
        skipped = []
        counter = [0]
        for product in products:
            before_checks = counter[0]
            try:
                outcome = sync_product(product, work_dir, mirror, counter)
            except (KeyboardInterrupt, SystemExit):
                raise
            except Exception as error:
                print(f"  Result: FAILED, {product.name}: {type(error).__name__}: {error}")
                outcome = Outcome(ok=False)
            cross_checks += counter[0] - before_checks
            if not outcome.ok:
                skipped.append(product.name)
            elif outcome.changed:
                changed_products.append((product.name, outcome.version, product.target))

        failed = len(skipped)
        changed = len(changed_products)
        print("\nSummary")
        print("-------")
        print(f"  Products processed:     {len(products)}")
        print(f"  Products failed:        {failed}")
        print(f"  Digest cross-checks:    {cross_checks} matched")
        print(f"  Rendered files changed: {changed}")
        if skipped:
            print("\nSkipped products:")
            for name in skipped:
                print(f"  {name}")
            print("A skipped product keeps the version it has in the tap.")

        if mode == "dry-run":
            if failed:
                print("\nThe dry run ends with a failure because a product was skipped.")
                return 1
            if changed == 0:
                print("\nNo changes: every rendered file is already in the tap.")
                return 0
            print("\nDry run finished. Nothing was written to the tap.")
            return 0

        if changed == 0:
            if failed:
                print("\nNo file changed, so nothing was written or committed.")
                return 1
            print("\nNo changes: every rendered file is already in the tap.")
            return 0
        return apply_changes(work_dir, changed_products, skipped, failed)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

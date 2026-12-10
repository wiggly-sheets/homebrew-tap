# Tap automation

This directory makes the tap the single source of truth for every cask and formula
in it. The files under `Casks/` and the formulae at the repository root are
generated output. Nobody edits them by hand: when a product changes, you edit its
template, you delete the generated file, and the generator writes the new tap
file.

There are three moving parts.

`products.json` holds the per-product configuration. For each product it records
the upstream GitHub repository, the kind of file it renders (`cask` or
`formula`), the checksum sidecar of the release, one asset and one placeholder
per architecture, and the path in the tap where the rendered file goes. The
version placeholder defaults to `VERSION_PLACEHOLDER` and the sidecar to
`checksums.txt`, so a product names them only when it differs. It is the only
place where the upstream repositories are named.

`templates/` holds the cask and formula sources, one file per product. The
templates carry everything about a product that a human cares about: the
description, the zap trash list, the macOS dependency, the app bundle name and
the caveats.

`sync-tap.sh` is the entry point of the generator and `sync_tap.py` is the
generator itself. The wrapper keeps one command for the daily job, the
documentation and the tap's own automation. The generator reads the
configuration, resolves the latest release of each upstream repository, renders
the templates and writes the result into the tap.

## The generator contract

`automation/sync-tap.sh --dry-run` resolves every product's latest upstream
release, cross-checks the digest against the published checksum sidecar, renders
the template into a temp copy, lints it, and prints a report. It writes nothing
to the repository. This is the default mode.

`automation/sync-tap.sh --apply` does the same checks, then writes the rendered
files into the repository, commits, and pushes to `main` with a fast-forward
only. It refuses to write anything when the working tree already holds a change
to a tracked file, so the commit holds the work of the generator alone.

A configuration that fails the validation is a bug in the tap, not in a release:
the run ends with exit code 2 before the first call to GitHub. A release that is
missing, a digest that disagrees with the sidecar and a render or lint that fails
are per-product failures: that product is skipped and the run ends with exit
code 1.

A product that fails is skipped. The file of a skipped product is never written
into the tap, and the other products sync as usual. The report names the
skipped products, the commit that the apply step makes names them too, and the
run ends with a non-zero exit code, so that the daily job turns red. A skipped
product keeps the version it has in the tap until someone fixes it.

`automation/sync-tap.sh --product <name>` restricts the run to one product, which
is how you test a single product. It combines with either `--dry-run` or
`--apply`.

## What the machine writes

Only two values are ever machine-written: the version and the sha256. All the
product copy stays in the template and is curated by hand. If you want to change
the wording of a cask description, you change the template, you delete the
generated file from the tap, and the next run carries that change into the tap.

The generator refuses to write a product when the release checksum sidecar
disagrees with the digest GitHub reports. Homebrew's own CI does not validate
digests, so a mismatch means the tap would publish a file that nobody can
verify. The product is skipped, the other products still sync, and the run ends
with a non-zero exit code.

Every generated tap file starts with a marker line that names the template it
comes from. The marker tells a reader that the file is generated output and
points them at the template, which is the file to edit. For the cask of fluor
the marker reads:

    # Generated from automation/templates/fluor.rb. Edit the template, not this file.

The generator recognises a marker line by its prefix: the first line must
start with `# Generated from `. The rest of the file must still match a render
byte for byte, the current render or a re-render with the version and digests
the tap file already holds. A tap file whose body matches neither counts as a
hand edit, and the remedy is to delete the tap file, so that the next run
writes it again from the template.

To change a cask or a formula, edit its template, delete the generated file from
the tap and let the next run of the generator write the new text into the tap.
The version and the digest come from the upstream release, so nothing is lost
when the file is deleted.

The generator compares the body of the tap file with the new render, after it
removes the marker line from both sides. When the bodies are equal and the tap
file has no marker line yet, the next write adds the marker line to the tap
file. When the bodies differ, the generator renders the template again with the
version and the digests that the tap file already holds. A match means the tap
file is the generated output of the previous release, so the new version and
digest update it. When neither body matches, the product is skipped and its
file is left alone with the content it has, so a hand edited tap file or a stale
template is never overwritten silently. The other products still sync and the
run ends with a non-zero exit code.

A tap file that is not in the tap at all is not a hand edit. It means that the
file has to be written, so the generator creates it from the template, counts the
product as changed and puts it in the write set of the apply run. The report
says that the tap file is missing and that it will be created. This is the way a
change of a template reaches the tap: change the template, delete the generated
file in the same commit and let the next run of the daily job write the file
again.

## The templates and the lint

The tap's own CI runs `brew style` on the whole tap, and Homebrew's RuboCop
configuration parses every `.rb` file it finds. A cask template is safe: it is
a block, not a class, so it never collides with the generated cask. Every cask
template is named `<product>.rb` and starts with the frozen string literal
comment and an empty line:

    # frozen_string_literal: true

The empty line is required as well: Homebrew's RuboCop configuration wants an
empty line after the magic comment.

A formula template cannot be linted that way. The template and the generated
formula both open a class of the same name and both define `install`, so the
`Lint/DuplicateMethods` cop reports the template as a duplicate. A disable
comment does not settle it: the same cop reports the comment as redundant as
soon as the generated file is absent, which happens in the commit that deletes
the generated file. A formula template is therefore named
`<product>.rb.tmpl`. The lint of the tap skips that suffix, so the class of the
formula exists only once in the tap, and the rendered formula is the file the
lint checks.

The rendered tap file must carry neither the magic comment nor the empty line.
Homebrew's own cask files do not freeze their strings, and a frozen string in a
cask can break the cask DSL at runtime. The generator removes the comment and
the empty line from the template before it renders it, so the file in the tap
starts with the marker line and holds no frozen string literal comment.

## The generator and the lint

The tap's CI runs ShellCheck and shfmt on the two shell files of the automation,
`automation/sync-tap.sh` and `automation/tests/sync-tap.test.sh`. They are
formatted the way Homebrew formats its own shell scripts: two spaces of
indentation and `then` and `do` on a line of their own. The file
`.shellcheckrc` in the root of the tap turns off the same three ShellCheck
checks that Homebrew turns off for its own scripts. The file makes a local
ShellCheck run report the same findings as the run of the tap's CI.

`automation/sync_tap.py` is linted with `ruff`. The settings live in
`pyproject.toml`, which select the pycodestyle, Pyflakes, warning and import
rules at a line length of 120. The generator-test job in
`.github/workflows/tests.yml` installs a pinned `ruff` and runs `ruff check`
over the file, so a local `ruff check automation/sync_tap.py` with that version
reports what the CI reports.

## Reproducing the lint locally

`brew style <tap-name>` lints the tap clone that Homebrew keeps under its
Library/Taps directory, and Homebrew's RuboCop configuration excludes the
Sorbet sigil cops for everything in that tap. Running `brew style .` in a
working copy outside that directory reports Sorbet sigil complaints for the
templates that the tap's CI does not report, so the two runs do not agree.

Use a scratch tap under the Homebrew Library/Taps directory when the exact CI
verdict matters:

    mkdir -p $(brew --prefix)/Library/Taps/zzscratch/homebrew-tap
    git archive HEAD | tar -x -C $(brew --prefix)/Library/Taps/zzscratch/homebrew-tap
    cd $(brew --prefix)/Library/Taps/zzscratch/homebrew-tap
    git init
    brew style zzscratch/tap

Remove the scratch directory when you are done with it.

## The daily schedule

The daily schedule lives in `.github/workflows/sync-tap.yml`. The workflow runs
once a day at 11:00 UTC. The same job can also be started by hand from the
Actions tab, which is what you do when you want the tap refreshed before the
next scheduled run.

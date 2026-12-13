# AGENTS.md

## What this repository is

This repository is the one Homebrew tap for every wiggly-sheets product. It is the tap `wiggly-sheets/homebrew-tap`, and it holds eleven casks under `Casks/` and three formulae, `tfm.rb`, `borders.rb` and `sketchybar.rb`, at the root of the repository.

Every cask and every formula in the tap is generated output. The source of truth is the template of the product, `automation/templates/<product>.rb` for a cask and `automation/templates/<product>.rb.tmpl` for a formula, together with the entry of the product in `automation/products.json`. The generator that turns the two into a tap file is `automation/sync-tap.sh`, a small wrapper around `automation/sync_tap.py`.

Never hand edit a file under `Casks/` and never hand edit the formula at the root. Edit the template and let the generator write the tap file. A hand edit does not survive a run of the generator. The generator compares the body of the tap file with the new render. When those differ, it re-renders the template with the version and digests already in the tap file. A match means the tap file is the generated output of the previous release, and the new release updates it. When neither body matches, the generator skips that product and leaves its file alone. The other products still sync and the daily job turns red. The skipped product keeps the version it has in the tap until someone fixes the hand edit. The run fails on purpose, so that a hand edit is never overwritten silently.

A generated file starts with one marker line, `# Generated from <template>. Edit the template, not this file.` The generator recognises a marker line by its prefix: the first line must start with `# Generated from `. The rest of the file must still match a render byte for byte, the current render or a re-render with the version and digests the tap file already holds, or the product is skipped as a hand edit and the run fails.

A generated file that is missing from the tap is not a hand edit. It means that the file has to be written, and the next run writes it from the template. That is the way a change of a template reaches the tap: change the template, delete the generated file in the same commit, and let the next run of the daily job write the file again. The version and the digest come from the upstream release, so nothing is lost when the file is deleted.

This guide explains the rules and the steps. `automation/README.md` explains the mechanics of the tool.

## What the machine writes and what a human writes

Only two values in a tap file are machine written: the version and the sha256 digest. Everything else about the product is curated by hand in the template. That is the description, the zap trash list, the macOS dependency, the app bundle name and the caveats. Change the template when you want to change any of them. To land that change in the tap, delete the generated file of the product in the same commit as the change of the template, and let the next run of the daily job write the file again from the template. A generated file that is still in the tap is updated when it matches the new render or a re-render with the tap's existing version and digests. Any other body is skipped, so the run ends with a non-zero exit code and the file keeps the content it has. A hand edit of a generated file is never overwritten silently.

## A new release of an existing product

Nothing has to be done by hand. The daily job in `.github/workflows/sync-tap.yml` runs at 11:00 UTC. It reads the latest stable release of each upstream repository, checks the digest that GitHub reports against the checksum file that the release publishes, renders the template, lints the result and pushes the new tap file to `main`.

The upstream product repositories follow the release contract in [docs/release-contract.md](docs/release-contract.md). Every one of them implements that contract in its own Makefile, and no file of it is fetched over the network.

The contract also covers the development loop and the changelog. `make run` builds, installs into `~/Applications` and launches in every product; `make verify` checks the artifact that CI will ship; `make test` checks the changelog shape before the suite. Every product keeps a Keep a Changelog file with `[Unreleased]` and dated version sections, and `make release VERSION=x.y.z` moves `[Unreleased]` to the version, tests, builds, verifies, commits the bump and creates the tag. A release starts only with a pushed tag; no workflow creates one.

For the job to publish a release, that release must hold two things.

1. An asset whose name matches the pattern of the product in `automation/products.json`. A pattern may hold `{version}`, which the generator replaces with the release tag without its leading `v`. A product with two assets has one pattern per asset.
2. A checksum file, named as the `sidecar` of the product in `automation/products.json`. The name of that file may hold `{version}` as well. One of its lines holds the digest and the name of the asset, separated by spaces:

   ```
   522894d5b8c0b7bfddc584b7e03a114f9e7bb74876c6c0cb7f4943aa8289f850  Fluor.dmg
   ```

A prerelease is ignored, because the job reads the latest release that GitHub reports as the latest one. If the digest that GitHub reports and the checksum file disagree, that product is skipped and its file is not written, while the other products still sync and the job turns red. If a release changes the name of its asset, change the pattern in `automation/products.json` first, or the job reports that the release does not hold the file.

To start the job by hand, open the Actions tab of the repository, choose the workflow "sync tap with upstream releases" and use the "Run workflow" button.

## A completely new product

1. Publish the first release of the product upstream. It needs the asset and the checksum file, in the shape described above.
2. Write the template in `automation/templates/<product>.rb` for a cask and in `automation/templates/<product>.rb.tmpl` for a formula. Follow the shape of an existing template: the marker line that names the template and the placeholders that the generator replaces. A cask template also starts with the frozen string literal comment and an empty line, because the lint of the tap parses it; a formula template carries neither, because a `.rb` formula template would be parsed as a second copy of the formula.
3. Add the entry of the product in `automation/products.json`. The entry names the upstream repository, the kind (`cask` or `formula`), the template, the path that the rendered file takes in the tap, and one pattern and one placeholder per asset. The version placeholder defaults to `VERSION_PLACEHOLDER` and the checksum file to `checksums.txt`; set `version_placeholder` or `sidecar` only when a product differs.
4. Run the generator in dry run mode and read the report: `automation/sync-tap.sh --dry-run --product <product>`. The report says whether the release resolved, whether the digests agreed and whether the rendered file passes the lint. It writes nothing to the repository.
5. Commit the template and the configuration. Do not commit a rendered cask, because the generator writes that file.
6. Let the next run of the job write the cask. Start the job by hand from the Actions tab when you do not want to wait for the schedule.

Keep to these rules in the template of a new product.

- Give a cask for a macOS only application a `depends_on macos: :<release>`. Homebrew reports a cask that has an `app` stanza and no macOS dependency.
- A product that ships both architectures uses an `arch = on_arch_conditional` segment in the URL and a `sha256 arm:`/`intel:` pair. Only a product that cannot run on Intel uses `depends_on arch: :arm64`.
- Keep the platform out of the description. "macOS", "Mac OS" and "OS X" in the description of a cask are reported by the style check of Homebrew.
- Write the zap trash list in alphabetical order.
- Put a formula in the root of the repository, because this tap has no `Formula` directory. Put the casks in the directory named `Casks`.

## The Homebrew rules that bite

- The casks go into the directory named `Casks` and the formula lives in the root of the repository. `Formulae` is not recognised at all.
- The files of the tap carry no Sorbet sigil and no frozen string literal comment. The style check of Homebrew exempts a tap from the sigil rules, and it accepts a missing frozen string literal comment only in the files that sit in a cask or a formula directory. A template needs the comment, because it sits in neither, and the generator strips the comment before it writes the tap file.
- The audit of Homebrew only checks the format of a digest. It never checks that the digest is the digest of the file that the URL points to. That is why the generator compares the digest with the checksum file that the release publishes.

## Check your work before you commit

Run the generator in dry run mode. `automation/sync-tap.sh --dry-run` resolves every product, cross-checks the digests, renders the templates and lints the result in a temporary copy of the tap, and it writes nothing. It ends with a non-zero exit code when a product fails, because a failed product is skipped and the failure has to stay visible. The report names the skipped product and the reason. A product whose tap file is missing is not a failure: the report says that the tap file is missing and that it will be created, and the product counts as changed. A product whose tap file is in the tap is updated when its body matches the new render or a re-render with the tap's existing version and digests. Any other body is skipped, the run ends with a non-zero exit code, and the file keeps the content it has. Add `--product <product>` to look at a single product. Do not run `--apply` by hand: that mode writes the files, commits them and pushes to `main`, and the daily job owns that.

The generator validates the whole configuration before it calls GitHub: a malformed entry, a `kind` that is not `cask` or `formula`, a duplicate name or target, a relative target that leaves the tap, an overlapping placeholder or a missing template ends the run with exit code 2 and a message on stderr. An apply run also refuses to write anything when the working tree already holds a change to a tracked file, so a commit never mixes the generator's work with another change.

A change of a template only reaches the tap when the generated file is deleted, so delete the file of that product in the same commit as the change of the template, and read the report of the next run to see that the file will be created.

Run the lint the way the CI runs it. A lint outside the Library directory of Homebrew reports findings that the CI does not report, so put the committed files into a scratch tap first:

```
mkdir -p $(brew --prefix)/Library/Taps/zzscratch/homebrew-tap
git archive HEAD | tar -x -C $(brew --prefix)/Library/Taps/zzscratch/homebrew-tap
cd $(brew --prefix)/Library/Taps/zzscratch/homebrew-tap
git init
brew style zzscratch/tap
```

The scratch tap must hold the committed files, because the CI checks out the commit, and a file that is not committed is not linted by the CI.

Remove the scratch directory when you are done with it.

The CI of the tap lints the whole repository, so a new shell script and a new template have to satisfy the style rules of Homebrew as well. `brew test-bot --only-tap-syntax` runs `brew style` over the tap, and that covers RuboCop for the Ruby files, ShellCheck and shfmt for the shell scripts, and actionlint for the workflow files. The generator-test job in `.github/workflows/tests.yml` runs `ruff check` over `automation/sync_tap.py`; the settings live in `pyproject.toml`.

## The paths that matter

- `Casks/` holds the generated cask files. Never edit them.
- `tfm.rb`, `borders.rb` and `sketchybar.rb` are the generated formulae at the root of the repository. Never edit them.
- `automation/templates/` holds the templates, one per product. Edit these.
- `automation/products.json` holds the configuration: the upstream repository, the release assets, the checksum file and the target path of every product.
- `automation/sync-tap.sh` is the generator entry point, a wrapper that runs `automation/sync_tap.py`.
- `automation/README.md` explains the mechanics of the generator and of the lint.
- `.github/workflows/sync-tap.yml` is the daily job.
- `.github/workflows/tests.yml` holds the checks of the tap.
- `README.md` holds the table of the products.

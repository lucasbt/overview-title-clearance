# Contributing

Thanks for helping. This extension is intentionally small, so changes should be
too. Read `AGENTS.md` for the engineering rules; this page covers the process.

## Before you start

- **Bugs:** open an issue with your GNOME Shell version, a screenshot of the
  Overview, whether other extensions are enabled (especially ones that replace
  the dash or change the Overview), and the output of
  `journalctl --user -b -g "JS ERROR|overview-title-clearance"`.
- **New behavior or support for another Shell version:** open an issue first, so
  we agree it fits the scope before you write code.
- **Problems that belong to GNOME Shell itself** should also be reported to the
  [gnome-shell issue tracker](https://gitlab.gnome.org/GNOME/gnome-shell/-/issues).

## Making a change

1. Fork the repository and create a branch from `main`:
   `feature/…`, `fix/…`, `docs/…`, `chore/…` or `ci/…`.
2. Keep the change focused. One concern per pull request.
3. Follow the rules in `AGENTS.md`. The ones that break things most often:
   - restore every override in `disable()` (use `InjectionManager`);
   - no logging in committed code;
   - the layout must not depend on whether a workspace is focused or a
     scaled neighbour;
   - do not change the `uuid`.
4. Commit with [Conventional Commits](https://www.conventionalcommits.org/),
   for example `fix: keep the title above the dash on secondary monitors`.

## Checking your change

```bash
npm install --allow-remote=root   # once; see the note below
python3 -m json.tool metadata.json > /dev/null
npm run lint      # ESLint with the GNOME Shell rules
npm test          # unit tests (Node.js 24, the version CI uses)
npm run smoke     # headless GNOME Shell test, about 30 seconds
npm run pack
```

The linter uses `eslint-config-gnome`, which is not on the npm registry. It is
pinned to the same commit GNOME Shell 51 uses and installed from a tarball on
gitlab.gnome.org. npm 11+ refuses remote dependencies by default, so the install
needs `--allow-remote=root` (it only allows what `package.json` itself declares).

CI runs the lint and the unit tests on every pull request. It cannot run the
smoke test (there is no GNOME Shell on the runner), so run that one yourself.

The smoke test starts its own isolated GNOME Shell, so it does not touch your
running desktop. It needs `gnome-shell`, `gnome-text-editor`, `dbus-run-session`,
`gdbus` and `python3`. See "Validation" in `AGENTS.md` for what it checks.

Put logic that does not need the Shell in `geometry.js` and cover it with a unit
test. If your change adds a file the extension imports, add it to `--extra-source`
in the `pack` script and in `tests/smoke/run.sh`.

For layout changes, also look at the Overview in a real session. On Wayland you
must log out and back in to load new code. Disable other Overview-related
extensions while testing, and say in the PR which Shell version you used.

## Before uploading to extensions.gnome.org

The upload page suggests running [Shexli](https://pypi.org/project/shexli/), a
static analyzer for packaging and review issues. It is optional and not part of
CI. Run it in a throwaway virtualenv on the packed zip:

```bash
python3 -m venv /tmp/shexli-venv
/tmp/shexli-venv/bin/pip install -U shexli
npm run pack
/tmp/shexli-venv/bin/shexli overview-title-clearance@lucasbt.shell-extension.zip
```

**Known false positive: `EGO-M-004`** on `shell-version`. Shexli 0.2.1 (the latest
release when this was written) treats any Shell major version above 50 as an
"implausible future release", so `"51"` is flagged even though GNOME Shell 51
exists and is the tested version. It is a limit hard-coded in the analyzer
(`analyzer/rules/metadata.py`), not a problem with `metadata.json`. Do not lower
`shell-version` to silence it: list only versions that were actually tested. Any
other finding is worth looking at.

## Icon and screenshots

`assets/` holds the icon and the before/after screenshots used by the README and
the extensions.gnome.org page. They are not part of the zip. The icon is set on
the extension's page on the site after the upload, not in `metadata.json`.
`assets/screenshots/store/` holds the captioned copies for the site, numbered
(`1-before.png`, `2-after.png`) so they load in that order. If you regenerate the
screenshots, recreate these from the new ones.

If your change alters how the Overview looks, regenerate the screenshots:

```bash
tools/screenshots.sh
```

It starts an isolated headless GNOME Shell (same requirements as the smoke test),
so nothing from your desktop appears in the images. Do not commit screenshots of a
real desktop.

## Pull requests

- Open the PR into `main`. The branch is protected: changes only land through a
  pull request, the "Lint and unit tests" check must pass, and PRs are merged with
  squash (linear history). Nobody can push to `main` directly, admins included.
- Describe what you changed, why, and how you tested it (version, steps, result).
- Update `README.md` when you change behavior, supported versions, or known
  limitations. Only list a Shell version in `metadata.json` if you tested it.
- Add a line under `[Unreleased]` in `CHANGELOG.md` when users would notice the
  change.
- Do not change `version-name`, `version` or the version in `package.json`. The
  maintainer does that in a release PR (see "Releasing" in `AGENTS.md`); the
  project follows [Semantic Versioning](https://semver.org/).

## License

By contributing you agree that your contribution is licensed under
GPL-3.0-or-later, the license of this project.

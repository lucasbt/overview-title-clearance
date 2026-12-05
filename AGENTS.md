# AGENTS.md

Guidance for AI agents and contributors working on **Overview Title Clearance**,
a small GNOME Shell extension that keeps the window title above the dash in the
Overview.

## Project scope

- Target: GNOME Shell 51 (tested on 51.1), Wayland, extension API in ES modules.
- The extension is two method overrides and one helper. Keep it that small.
  Do not add settings, UI, or features that are not about the title/dash overlap.
- It depends on Shell internals (`WorkspaceLayout`, `WindowPreview`). That is a
  known cost; see "Known limitations" in `README.md`.

## Repository map

```text
extension.js   # The extension: overlapHeights override, _adjustSpacingAndPadding
               # override. Talks to the Shell; not importable outside it.
geometry.js    # Pure math (unscaleStageY, clearedBottom). No imports, unit-tested.
tests/unit/    # node:test tests for geometry.js
tests/smoke/   # Headless GNOME Shell test (run.sh, measure.js)
package.json   # Scripts (lint, test, smoke, pack, check). Dev dependencies only.
eslint.config.js  # Same rules as GNOME Shell 51 (eslint-config-gnome)
.github/workflows/ci.yml  # Versions, lint and unit tests on PRs and main
assets/        # Icon (icon.svg, icon.png) and before/after screenshots. For the
               # README and the extensions.gnome.org page; NOT part of the zip.
               # assets/screenshots/store/ has the captioned copies (1-before.png,
               # 2-after.png) uploaded to the site, and before-after.gif is the README
               # animation; the script does not make either.
tools/screenshots.sh  # Regenerates assets/screenshots/ from a headless Shell
metadata.json  # uuid, name, description, shell-version, url, version
CHANGELOG.md   # Release notes (Keep a Changelog), one section per version
README.md      # Problem, cause, behavior, compatibility, limitations, install
CONTRIBUTING.md
LICENSE        # GPL-3.0-or-later
```

## Engineering rules

1. **Restore everything on disable.** Overrides go through `InjectionManager`,
   and `disable()` calls `clear()` and drops the reference. Create nothing in
   the constructor or at import time.
2. **No logging in committed code.** No `console.log`, `print` or `log()`.
   Extensions review rejects noisy logging. Use temporary logging while
   debugging and remove it before committing.
3. **Do not guess about the Shell.** The code is the source of truth: read the
   matching tag of `js/ui/workspace.js`, `windowPreview.js` and
   `workspacesView.js` from the gnome-shell repository for the version you
   target. Do not change the layout math on a hunch; measure first.
4. **Stock layout assumed.** The extension reads `Main.overview.dash` and
   monitor geometry. Do not add special cases for other docks or extensions
   unless they were reproduced and tested.
5. **Layout independence.** The result must be the same for the focused
   workspace and for a neighbouring (scaled) one, in either order of opening the
   Overview. That is the bug this extension exists to fix. Do not reintroduce a
   dependency on the workspace's current on-screen scale.
6. **No private data.** No paths, usernames or screenshots with personal
   content in the repository.
7. **Keep `CHANGELOG.md` current.** A PR that changes what users see adds a line
   under `[Unreleased]`.
8. **`uuid` is permanent.** `overview-title-clearance@lucasbt` identifies the
   extension on extensions.gnome.org. Do not change it.
9. **`shell-version`.** List only versions that were actually tested. `metadata.json`
   lists the major version (`"51"`); "Tested with" in `README.md` names the exact
   version tested (`51.1`). Keep both in step.
10. **License.** GPL-3.0-or-later. Keep the SPDX header at the top of
   `extension.js`.

## Validation

Run all of these before a PR and put the result in the description:

```bash
python3 -m json.tool metadata.json > /dev/null   # metadata is valid JSON
npm run lint                                     # ESLint, GNOME Shell's rules
npm test                                         # unit tests (node:test)
npm run smoke                                    # headless GNOME Shell test
npm run pack                                     # the extension packs cleanly
```

- **CI** (`.github/workflows/ci.yml`) runs the JSON check, the version
  consistency check, lint and unit tests on every PR and on `main`. It does **not** run the smoke test or the pack: the
  runner has no GNOME Shell, so run `npm run smoke` and `npm run pack` yourself
  and report them in the PR. After editing the workflow, run `actionlint`.
- **Lint** uses `eslint-config-gnome` pinned to the same commit as GNOME Shell 51,
  so the code follows the Shell's style. Fix findings instead of disabling
  rules; a disable needs a comment saying why (see `no-invalid-this` in
  `extension.js`). Run `npm install --allow-remote=root` once: npm 11+ refuses
  remote dependencies by default, and this one is a pinned tarball from
  gitlab.gnome.org (the package is not on the npm registry).
- **Unit tests** cover `geometry.js`. Keep Shell-independent logic there so it
  can be tested; `extension.js` should stay a thin layer over it.
- **Smoke test** (`tests/smoke/run.sh`) starts a private, headless GNOME Shell
  (own D-Bus and settings, no access to your desktop), installs the **packed**
  extension, opens two maximized windows on two workspaces, and checks that the
  extension is ACTIVE, the Shell logs no JS errors, and no window title is drawn
  over the dash: on workspace 1, after switching to workspace 2 inside the
  Overview, and after reopening. It takes about 30 seconds and needs
  `gnome-shell`, `gnome-text-editor`, `dbus-run-session`, `gdbus` and `python3`.
  `tests/smoke/measure.js` mirrors constants from the Shell's `windowPreview.js`
  (`ICON_SIZE`, `ICON_OVERLAP`, `ICON_TITLE_SPACING`); re-check them against the
  Shell version you target.
- Any new file the extension imports must be added to `--extra-source` in the
  `pack` script and in `tests/smoke/run.sh`, or it will be missing from the
  package and the extension will fail to load.
- The smoke test must fail when it should. When you change it, check that it
  fails for a no-op extension, for a runtime error in an override, and for a
  file missing from the package.
- It does not replace a look at a real session. For layout changes, also check
  the Overview on your desktop (Wayland needs a logout/login to load new code).

`journalctl --user -b -g "JS ERROR|overview-title-clearance"` must show no
errors from the extension. State the Shell version you tested in the PR.

## Change workflow (mandatory)

Never commit directly to `main`. The branch is protected on GitHub: a pull
request is required (admins included), the "Lint and unit tests" check must pass,
history is linear (squash merge), and force pushes and deletion are blocked.
Approvals are not required, because a PR author cannot approve their own PR.

1. **Branch** from an up-to-date `origin/main`: `feature/`, `fix/`, `docs/`,
   `chore/`, `ci/`.
2. **Commit** with Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`).
3. **Run the validation above** and put the result in the PR description.
4. **Open a PR** into `main`. The work is not finished until the PR exists.

Changing behavior, supported versions or limitations also updates `README.md`.
If a change alters how the Overview looks, regenerate the screenshots with
`tools/screenshots.sh` and commit them. They must come from the headless Shell,
never from a real desktop, so no personal content ends up in the repository.

## Releasing

The project uses [Semantic Versioning](https://semver.org/) (`MAJOR.MINOR.PATCH`).

| Change | Bump |
|---|---|
| Fix, docs, tests, tooling; no change in what the extension does | PATCH |
| Behavior change that stays compatible, or support for another Shell version | MINOR |
| Dropping a supported Shell version, or a change users must react to | MAJOR |

Three version fields exist and mean different things:

- `version-name` in `metadata.json`: the semantic version (`1.0.0`), shown to
  users. This is the source of truth.
- `version` in `metadata.json`: an **integer** that extensions.gnome.org requires
  and increases by 1 on every upload to the site. It is not the semantic version.
- `version` in `package.json` and `package-lock.json`: kept equal to
  `version-name`. CI fails when they differ.

Do not touch any of them in a feature or fix PR. A release is its own PR
(`chore/release-vX.Y.Z`) that:

1. sets `version-name` (and bumps the integer `version` if the zip is going to
   extensions.gnome.org), and `version` in `package.json` and `package-lock.json`;
2. moves the `[Unreleased]` entries of `CHANGELOG.md` into a dated
   `[X.Y.Z]` section and updates the compare links at the bottom;
3. passes the full validation, including `npm run smoke` and `npm run pack`.

After it is merged, from an up-to-date `main`:

```bash
git tag -a vX.Y.Z -m "vX.Y.Z" && git push origin vX.Y.Z
npm run pack
gh release create vX.Y.Z overview-title-clearance@lucasbt.shell-extension.zip \
    --title "vX.Y.Z" --notes "<the CHANGELOG section>"
```

The zip attached to the release must be built from the tagged commit, and is the
file to upload to extensions.gnome.org. Tags are `vX.Y.Z`, annotated, and never
moved or deleted once published.

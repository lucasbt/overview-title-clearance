<div align="center">

<img src="assets/icon.png" alt="Overview Title Clearance icon" width="128" height="128">

# Overview Title Clearance

A GNOME Shell extension that keeps the window title above the dash in the
Overview.

</div>

<div align="center">

## Before and after

![Animation alternating between the window title drawn over the dash and the title staying above it](assets/screenshots/before-after.gif)

| Without the extension | With the extension |
|:---:|:---:|
| ![The window title is drawn over the dash](assets/screenshots/before.png) | ![The window title stays above the dash](assets/screenshots/after.png) |

Generated from an isolated headless GNOME Shell 51.1 (see `tools/screenshots.sh`),
so they contain nothing from a real desktop.

</div>

## The problem

In the Overview, the title under a window preview can be drawn on top of the
dash. It is most visible when a single window fills the workspace. It can also
differ between workspaces: the title overlaps the dash on one workspace and not
on another, and the result changes depending on which workspace was focused
when the Overview was first opened.

## Cause

`WorkspaceLayout._adjustSpacingAndPadding()` only shrinks the window area when
the title does not fit in the free space below it, and that free space includes
the dash area. It is also measured from the on-screen position of the workspace,
which includes the scale applied to inactive workspaces. A workspace first laid
out as a peeking neighbour sees more free space than when it is focused, and
the layout is not recomputed when it gains focus.

## What the extension does

- Reserves the dash height when laying out window previews, so the title stays
  above the dash.
- Measures the free space from the workspace position without the inactive
  workspace scale, so the result is the same for focused and neighbouring
  workspaces.

It overrides two methods with `InjectionManager` and restores them on disable.

## Compatibility

GNOME Shell 51. It depends on Shell internals (`WorkspaceLayout`,
`WindowPreview`), so other versions need to be checked before being listed.

**Tested with:** GNOME Shell 51.1.

## Known limitations

Anything other than the tested version is untested. This extension overrides two
Shell methods, so it can interact with other extensions that change the Overview.

- **Extensions that replace or hide the dash** (Dash to Dock, Dash to Panel,
  Ubuntu Dock, or hiding the dash in Just Perfection). The extension reads the
  height of the built-in dash (`Main.overview.dash`). If that dash is hidden or
  replaced, the reserved space is zero or wrong, and the title can overlap the
  replacement dock again.
- **Extensions that patch the same methods** (`WorkspaceLayout._adjustSpacingAndPadding`
  or `WindowPreview.overlapHeights`), such as other Overview layout or window
  preview extensions. Both patches run, in the order the extensions were
  enabled, and the layout can be wrong. Disabling them in a different order than
  they were enabled can also leave a patch in place until the next login.
- **Extensions that change workspace scale, spacing or window previews**
  (workspace thumbnails, window captions, vertical or custom Overview layouts).
  The extension assumes the stock layout, so the title may sit closer to or
  farther from the dash than intended.
- **Multiple monitors.** Only the primary monitor has the dash, but the reserved
  height is applied to every monitor, so windows on a secondary monitor may be
  smaller than needed.
- **Shell updates.** A new GNOME Shell version can change these internals. If
  the Overview looks wrong after an update, disable the extension and report it.

If the Overview looks wrong, disable this extension first to check whether it is
the cause:

```bash
gnome-extensions disable overview-title-clearance@lucasbt
```

## Install

Get it from
[extensions.gnome.org](https://extensions.gnome.org/extension/12178/overview-title-clearance/),
or install the zip from GitHub: download
`overview-title-clearance@lucasbt.shell-extension.zip` from the
[latest release](https://github.com/lucasbt/overview-title-clearance/releases/latest)
and run:

```bash
gnome-extensions install --force overview-title-clearance@lucasbt.shell-extension.zip
```

To build the zip from a clone instead:

```bash
npm run pack   # same as: gnome-extensions pack --force --extra-source=geometry.js .
```

Log out and back in (Wayland only discovers new extensions at login), then:

```bash
gnome-extensions enable overview-title-clearance@lucasbt
```

## Development

See [CONTRIBUTING.md](CONTRIBUTING.md) for how to run the linter, the unit tests
and the headless smoke test, and [AGENTS.md](AGENTS.md) for the engineering rules.

## License

GPL-3.0-or-later.

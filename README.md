# Overview Title Clearance

A GNOME Shell extension that keeps the window title above the dash in the
Overview.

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

## Install

From a clone:

```bash
gnome-extensions pack --force .
gnome-extensions install --force overview-title-clearance@lucasbt.github.io.shell-extension.zip
```

Log out and back in (Wayland only discovers new extensions at login), then:

```bash
gnome-extensions enable overview-title-clearance@lucasbt.github.io
```

## License

GPL-2.0-or-later.

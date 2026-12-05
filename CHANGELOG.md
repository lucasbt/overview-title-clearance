# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/spec/v2.0.0.html); see "Releasing" in
`AGENTS.md`.

## [Unreleased]

### Changed

- README: link to the extension's page on extensions.gnome.org in the install
  instructions.

## [1.0.1] - 2026-12-05

No change to the extension itself.

### Changed

- README: an animated before/after GIF at the top of the "Before and after"
  section.
- Numbered, captioned before/after screenshots for the extensions.gnome.org page
  (`assets/screenshots/store/`).

## [1.0.0] - 2026-12-05

First release.

### Added

- Keeps the window title above the dash in the Overview. It reserves the dash
  height when laying out window previews, and measures the free space below the
  windows without the scale GNOME Shell applies to inactive workspaces, so the
  result is the same for the focused workspace and for a neighbouring one.
- Supports GNOME Shell 51 (tested on 51.1).
- Unit tests for the geometry helpers, and a smoke test that runs the packed
  extension in an isolated headless GNOME Shell.
- ESLint with the GNOME Shell rules, and a CI workflow that runs the lint and the
  unit tests.

[Unreleased]: https://github.com/lucasbt/overview-title-clearance/compare/v1.0.1...HEAD
[1.0.1]: https://github.com/lucasbt/overview-title-clearance/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/lucasbt/overview-title-clearance/releases/tag/v1.0.0

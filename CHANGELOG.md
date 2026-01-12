# Changelog

All notable changes to this project will be documented in this file.

## [0.1.0] - 2025-01-12

### Added

- Initial release
- Per-window dimming using `:filtered` face remapping
- Full font-lock face support (keywords, functions, comments, etc.)
- Frame focus handling with `window-dim-dim-on-focus-out`
- Automatic theme change detection
- Interactive commands: `window-dim-adjust`, `window-dim-increase`, `window-dim-decrease`
- Buffer exclusion by regexp (`window-dim-exclude-buffer-regexp`)
- Mode exclusion by major mode (`window-dim-exclude-modes`)
- Configurable dimming intensity (`window-dim-fraction`)

# window-dim.el

Dim inactive Emacs windows. Combines the best of [dimmer.el](https://github.com/gonewest818/dimmer.el) and [auto-dim-other-buffers](https://github.com/mina86/auto-dim-other-buffers.el).

## Features

- **Per-window dimming**: Same buffer in multiple windows dims independently
- **Full face support**: Dims all font-lock faces (keywords, functions, comments, etc.)
- **Frame focus handling**: Optionally keeps last window highlighted when Emacs loses focus
- **Theme aware**: Automatically refreshes colors when theme changes
- **Interactive adjustment**: Commands to tweak dimming level on the fly
- **Exclusions**: Exclude buffers by name or major mode

## Installation

### Manual

Clone the repository and add to your `load-path`:

```elisp
(add-to-list 'load-path "/path/to/window-dim.el")
(require 'window-dim)
(window-dim-mode 1)
```

### use-package

```elisp
(use-package window-dim
  :load-path "/path/to/window-dim.el"
  :config
  (window-dim-mode 1))
```

## Usage

| Command | Description |
|---------|-------------|
| `M-x window-dim-mode` | Toggle window dimming |
| `M-x window-dim-adjust` | Set dimming fraction interactively |
| `M-x window-dim-increase` | Increase dimming by 0.1 |
| `M-x window-dim-decrease` | Decrease dimming by 0.1 |

## Configuration

```elisp
;; Dimming intensity (0.0 to 1.0, default 0.3)
(setq window-dim-fraction 0.3)

;; Keep last window highlighted when Emacs loses focus
(setq window-dim-dim-on-focus-out nil)

;; Buffer names to never dim (regexp)
(setq window-dim-exclude-buffer-regexp
      "\\`\\( \\|\\*Minibuf\\|\\*which-key\\|\\*transient\\)")

;; Major modes to never dim
(setq window-dim-exclude-modes
      '(compilation-mode
        magit-status-mode
        magit-log-mode
        magit-diff-mode
        magit-revision-mode))
```

## How It Works

Uses Emacs 27+ `:filtered` face remapping with window parameters. Each window has a `window-dim--dimmed` parameter that controls whether filtered face remaps apply, enabling true per-window dimming even for the same buffer.

## Requirements

- Emacs 27.1+

## License

GPL-3.0-or-later

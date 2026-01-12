;;; window-dim.el --- Dim inactive windows -*- lexical-binding: t -*-

;; Author: Alvaro
;; Version: 0.1.0
;; Package-Requires: ((emacs "27.1"))
;; Keywords: faces, convenience

;;; Commentary:

;; Per-window dimming using filtered face remapping.
;; Requires Emacs 27+ for the :filtered face syntax.

;;; Code:

(require 'color)
(require 'face-remap)

;;; Customization

(defgroup window-dim nil
  "Dim inactive windows."
  :group 'convenience
  :prefix "window-dim-")

(defcustom window-dim-fraction 0.3
  "Amount to dim inactive windows (0.0 to 1.0)."
  :type 'float
  :group 'window-dim)

(defcustom window-dim-dim-on-focus-out nil
  "Whether to dim all windows when Emacs loses focus."
  :type 'boolean
  :group 'window-dim)

(defcustom window-dim-exclude-buffer-regexp
  "\\`\\( \\|\\*Minibuf\\|\\*which-key\\|\\*transient\\)"
  "Regexp matching buffer names that should never be dimmed."
  :type 'regexp
  :group 'window-dim)

(defcustom window-dim-exclude-modes
  '(compilation-mode magit-status-mode magit-log-mode
    magit-diff-mode magit-revision-mode)
  "List of major modes that should never be dimmed."
  :type '(repeat symbol)
  :group 'window-dim)

;;; Internal variables

(defvar-local window-dim--remap-cookies nil
  "List of face remap cookies for this buffer.")

(defvar window-dim--faces
  '(default
    font-lock-builtin-face
    font-lock-comment-face
    font-lock-comment-delimiter-face
    font-lock-constant-face
    font-lock-doc-face
    font-lock-function-name-face
    font-lock-keyword-face
    font-lock-string-face
    font-lock-type-face
    font-lock-variable-name-face
    font-lock-warning-face
    font-lock-negation-char-face
    font-lock-preprocessor-face
    font-lock-regexp-grouping-backslash
    font-lock-regexp-grouping-construct)
  "Faces to dim in inactive windows.")

;;; Color blending

(defun window-dim--blend-color (color fraction)
  "Blend COLOR toward background by FRACTION."
  (let* ((bg (face-background 'default nil t))
         (bg-rgb (color-name-to-rgb bg))
         (fg-rgb (color-name-to-rgb color)))
    (when (and bg-rgb fg-rgb)
      (apply #'color-rgb-to-hex
             (cl-mapcar (lambda (f b)
                          (+ f (* fraction (- b f))))
                        fg-rgb bg-rgb)))))

;;; Face remapping (per-buffer)

(defun window-dim--ensure-remap ()
  "Ensure face remaps are installed in current buffer."
  (unless window-dim--remap-cookies
    (dolist (face window-dim--faces)
      (when (facep face)
        (let* ((fg (face-foreground face nil t))
               (dimmed-fg (when fg (window-dim--blend-color fg window-dim-fraction))))
          (when dimmed-fg
            (push (face-remap-add-relative
                   face
                   `(:filtered (:window window-dim--dimmed t)
                               (:foreground ,dimmed-fg)))
                  window-dim--remap-cookies)))))))

(defun window-dim--remove-remap ()
  "Remove face remaps from current buffer."
  (dolist (cookie window-dim--remap-cookies)
    (face-remap-remove-relative cookie))
  (setq window-dim--remap-cookies nil))

(defun window-dim--refresh-all-remaps ()
  "Refresh face remaps in all buffers (e.g., after theme change)."
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (window-dim--remove-remap)))
  (dolist (frame (frame-list))
    (window-dim--update-windows frame)))

;;; Window management

(defun window-dim--update-windows (&optional frame)
  "Update dimming state for all windows in FRAME."
  (let ((frame (or frame (selected-frame)))
        (selected (selected-window)))
    (dolist (window (window-list frame 'no-minibuf))
      (let* ((buffer (window-buffer window))
             (dominated (or (eq window selected)
                           (string-match-p window-dim-exclude-buffer-regexp
                                           (buffer-name buffer))
                           (with-current-buffer buffer
                             (memq major-mode window-dim-exclude-modes)))))
        ;; Ensure remap exists in buffer
        (with-current-buffer buffer
          (window-dim--ensure-remap))
        ;; Set window parameter
        (set-window-parameter window 'window-dim--dimmed (not dominated))))))

;;; Hook handlers

(defun window-dim--on-window-change (frame)
  "Handle window selection change in FRAME."
  (window-dim--update-windows frame))

(defun window-dim--on-focus-change ()
  "Handle frame focus change."
  (let ((frame (selected-frame)))
    (if (frame-focus-state frame)
        (window-dim--update-windows frame)
      (when window-dim-dim-on-focus-out
        (dolist (window (window-list frame 'no-minibuf))
          (set-window-parameter window 'window-dim--dimmed t))))))

;;; Interactive commands

;;;###autoload
(defun window-dim-adjust (fraction)
  "Interactively adjust dimming FRACTION (0.0 to 1.0)."
  (interactive
   (list (read-number "Dimming fraction (0.0-1.0): " window-dim-fraction)))
  (setq window-dim-fraction (max 0.0 (min 1.0 fraction)))
  (when window-dim-mode
    (window-dim--refresh-all-remaps))
  (message "Dimming fraction set to %.2f" window-dim-fraction))

;;;###autoload
(defun window-dim-increase ()
  "Increase dimming by 0.1."
  (interactive)
  (window-dim-adjust (+ window-dim-fraction 0.1)))

;;;###autoload
(defun window-dim-decrease ()
  "Decrease dimming by 0.1."
  (interactive)
  (window-dim-adjust (- window-dim-fraction 0.1)))

;;; Minor mode

(defun window-dim--on-theme-change (&rest _)
  "Handle theme change by refreshing face remaps."
  (when window-dim-mode
    (run-at-time 0.1 nil #'window-dim--refresh-all-remaps)))

(defun window-dim--enable ()
  "Enable window dimming."
  (add-function :after after-focus-change-function
                #'window-dim--on-focus-change)
  (add-hook 'window-selection-change-functions
            #'window-dim--on-window-change)
  (advice-add 'load-theme :after #'window-dim--on-theme-change)
  (advice-add 'enable-theme :after #'window-dim--on-theme-change)
  ;; Initial setup
  (dolist (frame (frame-list))
    (window-dim--update-windows frame)))

(defun window-dim--disable ()
  "Disable window dimming."
  (remove-function after-focus-change-function
                   #'window-dim--on-focus-change)
  (remove-hook 'window-selection-change-functions
               #'window-dim--on-window-change)
  (advice-remove 'load-theme #'window-dim--on-theme-change)
  (advice-remove 'enable-theme #'window-dim--on-theme-change)
  ;; Clean up all buffers
  (dolist (buffer (buffer-list))
    (with-current-buffer buffer
      (window-dim--remove-remap)))
  ;; Clear window parameters
  (dolist (frame (frame-list))
    (dolist (window (window-list frame 'no-minibuf))
      (set-window-parameter window 'window-dim--dimmed nil))))

;;;###autoload
(define-minor-mode window-dim-mode
  "Toggle dimming of inactive windows."
  :global t
  :group 'window-dim
  (if window-dim-mode
      (window-dim--enable)
    (window-dim--disable)))

(provide 'window-dim)
;;; window-dim.el ends here

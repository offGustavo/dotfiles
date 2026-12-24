;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!


;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
;; (setq user-full-name "John Doe"
;;       user-mail-address "john@doe.com")

;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-symbol-font' -- for symbols
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
(setq doom-font (font-spec :family "JetBrainsMonoNL Nerd Font" :size 18 :weight 'normal)
     doom-variable-pitch-font (font-spec :family "Adwaita Sans" :size 18))
;; (setq doom-font (font-spec :family "Iosevka Nerd Font Mono" :size 18))
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
;; (setq doom-theme 'doom-one)
;; Specify both a dark and light theme, like so and Doom will choose which one
;; to load based on your system light/dark setting:
;;
  ;; (setq doom-theme '(doom-tokyo-night   . doom-nord-light))   ; (DARK . LIGHT)
  (setq doom-theme '(doom-nord   . doom-nord-light))   ; (DARK . LIGHT)
;;
;; If you want more pro-active theme switching based on OS light/dark mode, look
;; up the `auto-dark' package.

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type 'relative)

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/Notes/")


;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `with-eval-after-load' block, otherwise Doom's defaults may override your
;; settings. E.g.
;;
;;   (with-eval-after-load 'PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look them up).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;; Alternatively, use `C-h o' to look up a symbol (functions, variables, faces,
;; etc).
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.

;;; Disable Evil Mode in MiniBuffer ---------------------------------------------------------------
;; NOTE: Disable Evil Mode in MiniBuffer
;; REF: https://github.com/doomemacs/core/issues/7780
;; evil-toggle-key (C-z) enables evil in the minibuffer.
;;
;; Alternatives:
;;   1. Always enable evil in the minibuffer
;;          (setopt evil-want-minibuffer t)
;;      This is annoying because we have to press ESC (or "fd") twice to abort:
;;      once to switch to normal state and once to quit the minibuffer.
;;   2. Like 1 but also default to emacs state in the minibuffer.
;;          (setopt evil-want-minibuffer t)
;;          (add-to-list 'evil-emacs-state-modes 'minibuffer-mode)
;;          ;; also in inactive mode for performance to avoid constant switching
;;          (add-to-list 'evil-emacs-state-modes 'minibuffer-inactive-mode)
;;      Then we only need to press ESC once to quit. But this is annoying due to
;;      issues with the cursor color:
;;         - The cursor will have a "warning" color in the minibuffer which is
;;           not elegant.
;;         - Actually, the color isn't even consistent due to a bug in evil, see
;;           my PR https://github.com/emacs-evil/evil/pull/2008.
;;         - When switching from the minibuffer to the main buffer, the cursor
;;           can sometimes stay in warning color for a short time, which is
;;           distracting.
(setopt evil-collection-setup-minibuffer t)
(after! evil
  ;; Ensure evil is initially off in the minibuffer
  (add-hook! 'minibuffer-setup-hook
             ;; PERF skip some lisp when this is already disabled. overkill?
             (when evil-local-mode
               (evil-local-mode -1)))
  ;; Sacrifice the current C-z binding (undo or helm-select-action).
  (undefine-key! :keymaps +default-minibuffer-maps evil-toggle-key)
  ;; evil-normal-state will enable evil in the buffer automatically
  (define-key! :keymaps +default-minibuffer-maps evil-toggle-key #'evil-normal-state)
  ;; TODO Should 'evil-ex-completion-map be added to +default-minibuffer-maps if
  ;;      evil is enabled? See also the C-s binding in config/default module.
  (define-key! :keymaps 'evil-ex-completion-map evil-toggle-key #'evil-normal-state))

;; NOTE: Remove Vertico C-k and C-j in Vertico
(after! vertico
  (map! :map vertico-map "C-k" nil)
  (map! :map vertico-map "C-j" nil))

;; NOTE: Remove Vertico C-K And C-J In Compile Mode
(after! compile
  (map! :map compilation-mode-map
        :n "C-j" nil
        :n "C-k" nil))

;;; System clipboard (explicit) ---------------------------------------------------------------
(setq select-enable-clipboard nil)
(global-set-key (kbd "C-S-c") #'clipboard-kill-ring-save)
(global-set-key (kbd "C-S-x") #'clipboard-kill-region)
(global-set-key (kbd "C-S-v") #'clipboard-yank)
(global-set-key (kbd "s-c") #'clipboard-kill-ring-save)
(global-set-key (kbd "s-x") #'clipboard-kill-region)
(global-set-key (kbd "s-v") #'clipboard-yank)

;;; Compile ---------------------------------------------------------------
(global-set-key (kbd "M-C")   #'compile)
(global-set-key (kbd "M-RET") #'recompile)

;;; Zoxide ---------------------------------------------------------------
(map!
 :leader
 :n
 :desc "Zoxide"
 "z z"
 #'zoxide-travel)

;;; FZF ---------------------------------------------------------------
(map!
 :n
 :desc "FZF Files"
 "M-."
 #'fzf)

(map!
 :n
 :desc "FZF Live Grep"
 "M-/"
 #'fzf-grep)

(map!
 :n
 :desc "FZF Buffers"
 "M-,"
 #'fzf-switch-buffer)

;;; EXWM ---------------------------------------------------------------
;; Only takes effect when the X session starts EXWM; see the top of exwm.el.
(load! "exwm")

;;; ORG ---------------------------------------------------------------
(after! org
  (custom-set-faces!
    '(org-document-title :height 1.8 :weight bold)
    '(org-level-1 :inherit outline-1 :height 1.5 :weight bold)
    '(org-level-2 :inherit outline-2 :height 1.3 :weight bold)
    '(org-level-3 :inherit outline-3 :height 1.15 :weight bold)
    '(org-level-4 :inherit outline-4 :height 1.05 :weight bold)))

(after! org
  (setq org-agenda-files (list org-directory)))

;;; Local libraries (lisp/) -------------------------------------------
(add-load-path! "lisp")
(require 'tatr nil t)

;;; Nvim-like editing --------------------------------------------------
;; Ported from the old vanilla config (.emacs.d), which mirrored nvim.

;; expandtab, tabstop/shiftwidth = 2 (`+guess' still adapts per file)
(setq-default indent-tabs-mode nil
              tab-width 2
              evil-shift-width 2)

;; Frame title like nvim's titlestring: "emacs <~/cwd>"
(setq frame-title-format
      '(:eval (format "emacs <%s>" (abbreviate-file-name default-directory))))

;; Code: no wrapping. Prose/Org: wrap at word boundaries.
(add-hook! 'prog-mode-hook (setq-local truncate-lines t))
(add-hook 'text-mode-hook #'visual-line-mode)

(setq treesit-font-lock-level 4)        ; most highlighting detail

(after! which-key
  (setq which-key-idle-delay 0.4))      ; like timeoutlen=400

;; guicursor: block in normal, bar in insert, hbar in replace/visual
(after! evil
  (setq evil-want-fine-undo t
        evil-visual-state-cursor 'hbar
        evil-replace-state-cursor 'hbar
        evil-operator-state-cursor 'hbar))

;; Completion popup: quicker, from the first character, RET is a newline
(setq +corfu-want-ret-to-confirm nil)
(after! corfu-auto
  (setq corfu-auto-delay 0.2
        corfu-auto-prefix 1))

(after! eglot
  (setq eglot-autoshutdown t            ; kill server with its last buffer
        eglot-sync-connect nil          ; don't block while it starts
        eglot-extend-to-xref t
        eglot-events-buffer-config '(:size 0 :format short)))

(map! :n   "-"     #'dired-jump         ; like oil / :e %:h
      :n   "M-e"   #'dired-jump
      :nvi "C-/"   #'comment-line       ; like gcc
      :nv  "C-j"   #'move-text-down     ; like mini.move / :m +1
      :nv  "C-k"   #'move-text-up
      :ni  "M-d"   #'duplicate-dwim     ; like :t. (replaces evil-multiedit's M-d)
      :ni  "C-,"   #'duplicate-dwim
      :n   "] TAB" #'+workspace/switch-right
      :n   "[ TAB" #'+workspace/switch-left)

;;; Terminal (ghostel) -------------------------------------------------
(autoload 'ghostel-compile "ghostel" nil t)
(autoload 'ghostel-recompile "ghostel" nil t)
(map! "M-m" nil)
(map! :prefix "M-m"
      "M-n" #'ghostel-new
      "M-c" #'ghostel-compile
      "M-r" #'ghostel-recompile)

;;; Multiple cursors ---------------------------------------------------
;; Emacs state (C-z): `multiple-cursors', bindings from rexim/tsoding.
(map! :e "C-;"   #'mc/edit-lines
      :e "C->"   #'mc/mark-next-like-this
      :e "C-<"   #'mc/mark-previous-like-this
      :e "C-S-d" #'mc/mark-all-like-this
      :e "C-\""  #'mc/skip-to-next-like-this
      :e "C-:"   #'mc/skip-to-previous-like-this)

;; Normal/visual state: `evil-mc', like the nvim module. A cursor added with
;; M-q stays put (cursors are frozen) so you can walk to the next spot; C-m
;; toggles the lock, and insert state unlocks them so the edit is mirrored.
;; ESC clears the cursors (Doom does that in `doom-escape-hook').
(after! evil-mc
  (defun +my/evil-mc-toggle-cursor ()
    "Add a cursor at point, or remove the one already there."
    (interactive)
    (if (evil-mc-undo-cursor-at-pos (point))
        (unless (evil-mc-has-cursors-p) (evil-mc-resume-cursors))
      (evil-mc-make-cursor-here)
      (evil-mc-pause-cursors)))

  (defun +my/evil-mc-toggle-lock ()
    "Freeze or unfreeze the fake cursors."
    (interactive)
    (if (evil-mc-frozen-p)
        (progn (evil-mc-resume-cursors) (message "Cursors: unlocked"))
      (evil-mc-pause-cursors)
      (message "Cursors: locked")))

  (defun +my/evil-mc-align ()
    "Pad with spaces so every cursor lands on the rightmost cursor's column."
    (interactive)
    (let* ((cursors (copy-sequence evil-mc-cursor-list))
           (markers (mapcar (lambda (pos) (copy-marker pos t))
                            (cons (point)
                                  (mapcar #'evil-mc-get-cursor-start cursors))))
           (target (apply #'max (mapcar #'evil-mc-column-number markers))))
      (mapc #'evil-mc-undo-cursor cursors)
      (dolist (m markers)
        (goto-char m)
        (let ((pad (- target (current-column))))
          (when (> pad 0) (insert (make-string pad ?\s)))))
      (goto-char (car markers))
      (dolist (m (cdr markers))
        (evil-mc-make-cursor-at-pos (marker-position m))
        (set-marker m nil))
      (set-marker (car markers) nil)))

  (add-hook! 'evil-insert-state-entry-hook
    (when (evil-mc-has-cursors-p) (evil-mc-resume-cursors)))

  (evil-ex-define-cmd "MultiCursorAlign" #'+my/evil-mc-align)

  (map! :map evil-mc-key-map
        :nv "M-q"   #'+my/evil-mc-toggle-cursor          ; add/remove cursor
        :nv "C-S-d" #'evil-mc-make-all-cursors           ; expand search
        :nv "C-n"   #'evil-mc-make-and-goto-next-match   ; add match next
        :nv "C-p"   #'evil-mc-make-and-goto-prev-match   ; add match previous
        :nv "M-n"   #'evil-mc-skip-and-goto-next-match   ; skip match next
        :nv "M-p"   #'evil-mc-skip-and-goto-prev-match   ; skip match previous
        :nv "<C-m>" #'+my/evil-mc-toggle-lock            ; toggle lock
        :n  "C-S-j" #'evil-mc-make-cursor-move-next-line ; add below
        :n  "C-S-k" #'evil-mc-make-cursor-move-prev-line)) ; add above

;; GUI only: tell C-m apart from RET so it can be bound on its own. When
;; nothing binds <C-m>, it falls back to RET.
(defun +my/distinguish-C-m-h (&optional frame)
  (with-selected-frame (or frame (selected-frame))
    (when (display-graphic-p)
      (define-key input-decode-map [?\C-m] [C-m])
      (define-key local-function-key-map [C-m] (kbd "RET")))))
(add-hook 'after-make-frame-functions #'+my/distinguish-C-m-h)
(+my/distinguish-C-m-h)

;;; Leader keys --------------------------------------------------------
;; Only the nvim keys that don't clash with a Doom prefix.
;; (defvar +my/doom-source-dir "~/dotfiles/doom/"
  ;; "Editable copy of this config. The one Emacs loads is in the Nix store.")
;;
;; (defun +my/find-files ()
;;   "Recursive file finder, like `FzfLua files'."
;;   (interactive)
;;   (if (executable-find "fd")
;;       (consult-fd default-directory)
;;     (consult-find default-directory)))

;; (map! :leader
;;       :desc "Find files (recursive)" "f f" #'+my/find-files
;;       :desc "Project files"          "f g" #'project-find-file
;;       :desc "Recent files"           "f o" #'consult-recent-file
;;       :desc "New buffer"             "f n" #'evil-buffer-new
;;       :desc "Doom config (dotfiles)" "f C" (cmd! (consult-fd +my/doom-source-dir))

;;       :desc "Alternate buffer"       "b a" #'mode-line-other-buffer
;;       :desc "Kill some buffers"      "b D" #'kill-some-buffers

;;       :desc "Grep"                   "s g" #'consult-ripgrep
;;       :desc "Grep word"              "s w" (cmd! (consult-ripgrep nil (thing-at-point 'symbol)))
;;       :desc "Registers"              "s \"" #'consult-yank-pop
;;       :desc "Command history"        "s c" #'consult-complex-command
;;       :desc "Man pages"              "s M" #'consult-man
;;       :desc "Compile errors"         "s q" #'consult-compile-error

;;       (:prefix-map ("r" . "replace")
;;        :desc "Replace"               "r" #'query-replace
;;        :desc "Replace regexp"        "g" #'query-replace-regexp
;;        :desc "Replace word"          "w"
;;        (cmd! (let ((w (thing-at-point 'symbol t)))
;;                (save-excursion
;;                  (goto-char (point-min))
;;                  (query-replace w (read-string (format "Replace %s with: " w)))))))

;;       :desc "Next error"             "q n" #'next-error
;;       :desc "Previous error"         "q p" #'previous-error

;;       :desc "cd"                     "z c" #'cd
;;       :desc "cd to file dir"         "z f"
;;       (cmd! (when buffer-file-name
;;               (cd (file-name-directory buffer-file-name))
;;               (message "cwd: %s" default-directory))))

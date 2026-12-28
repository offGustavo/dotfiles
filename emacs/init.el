;;; init.el --- Vim-like Emacs config -*- lexical-binding: t; -*-

;;; ------------------------------------------------------------
;;; Startup performance
;;; ------------------------------------------------------------
(setq gc-cons-threshold (* 50 1000 1000))
(add-hook 'emacs-startup-hook
          (lambda () (setq gc-cons-threshold (* 2 1000 1000))))

;; Add To path
(add-to-list 'load-path (expand-file-name "fih" user-emacs-directory))
(add-to-list 'custom-theme-load-path (expand-file-name "themes" user-emacs-directory))

;; Custom File
(setq custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file 'noerror 'nomessage)

;;; ------------------------------------------------------------
;;; Package manager
;;; ------------------------------------------------------------
(require 'package)
(add-to-list 'package-archives
             '("melpa" . "https://melpa.org/packages/") t)
(package-initialize)

;; First run: fetch archive indexes so :ensure can find packages.
(unless package-archive-contents
  (package-refresh-contents))

;; use-package is built in since Emacs 29. Install everything declared
;; with it automatically (built-ins like org are unaffected).
(require 'use-package)
(setq use-package-always-ensure t)

;;; ------------------------------------------------------------
;;; General (keybindings)
;;; ------------------------------------------------------------
;; Must load before any `general-define-key' call or `:general' keyword.
(use-package general
  :demand t)


;;; ------------------------------------------------------------
;;; Basic UI
;;; ------------------------------------------------------------
(tool-bar-mode 0)
(menu-bar-mode 0)
(scroll-bar-mode 0)
(show-paren-mode 1)
(blink-cursor-mode 0)
(column-number-mode 1)
(scroll-bar-mode -1)
(horizontal-scroll-bar-mode -1)
;; (add-to-list 'default-frame-alist '(undecorated . t))

(setq inhibit-startup-message t
      initial-scratch-message ""
      ring-bell-function #'ignore
      use-short-answers t)

;; Files: no backups, no lockfiles, auto-saves go to the temp dir
(setq make-backup-files nil
      create-lockfiles nil
      auto-save-file-name-transforms `((".*" ,temporary-file-directory t)))

;; Font (applies to every new frame too)
;; (add-to-list 'default-frame-alist '(font . "JetBrainsMonoNL NF-12"))
;; (set-frame-font "JetBrainsMonoNL NF-12" nil t)
;; Set your base monospace font and fixed-pitch face
(set-face-attribute 'default nil :font "JetBrainsMonoNL NF" :height 120)
(set-face-attribute 'fixed-pitch nil :inherit 'default)

;; Set your proportional (non-monospaced) font
(set-face-attribute 'variable-pitch nil :family "Adwaita Sans" :height 130)
(setq org-hide-emphasis-markers t)

;; Enable variable-pitch mode automatically in Org buffers
;; (add-hook 'org-mode-hook #'variable-pitch-mode)
;; (defun my/org-fixed-pitch-faces ()
;;   (dolist (face '(org-block org-block-begin-line org-block-end-line
;;                   org-code org-verbatim org-table org-formula
;;                   org-meta-line org-checkbox))
;;     (set-face-attribute face nil :inherit 'fixed-pitch)))

;; (add-hook 'org-mode-hook #'my/org-fixed-pitch-faces)
;; ;; if you switch themes at runtime:
;; (advice-add 'load-theme :after (lambda (&rest _) (my/org-fixed-pitch-faces)))

;; ;; Make code-ish Org faces monospace
;; (with-eval-after-load 'org
;;   (dolist (face '(org-block
;;                   org-block-begin-line
;;                   org-block-end-line
;;                   org-code
;;                   org-verbatim
;;                   org-table
;;                   org-formula
;;                   org-meta-line
;;                   org-checkbox
;;                   org-special-keyword
;;                   org-document-info-keyword))
;;     (set-face-attribute face nil :inherit 'fixed-pitch)))

;;; ------------------------------------------------------------
;;; Editing defaults (Vim-ish)
;;; ------------------------------------------------------------
;; Same as nvim: expandtab, tabstop/shiftwidth = 2
(setq-default indent-tabs-mode nil
              tab-width 2)

;; Frame title like nvim's titlestring: "emacs <~/cwd>"
(setq frame-title-format
      '(:eval (format "emacs <%s>" (abbreviate-file-name default-directory))))

;; `set undofile`: keep undo history across sessions
(use-package undo-fu-session
  :custom
  (undo-fu-session-directory (expand-file-name "undo-fu-session" user-emacs-directory))
  :config
  (undo-fu-session-global-mode 1))

;; `set spell` only for prose (md/org/txt), like the nvim FileType autocmd
(when (or (executable-find "hunspell") (executable-find "aspell"))
  (add-hook 'text-mode-hook #'flyspell-mode))

;; Tabs (`:tabnew`): tab bar only shows with 2+ tabs, like showtabline=1
(setq tab-bar-show 1)

;; Keep context around the cursor, like `set scrolloff=8`
(setq scroll-margin 0
      scroll-conservatively 101
      scroll-preserve-screen-position t)

;; `set number relativenumber`
(setq display-line-numbers-type 'relative)
(add-hook 'prog-mode-hook #'display-line-numbers-mode)
(add-hook 'text-mode-hook #'display-line-numbers-mode)

;; Code: no wrapping. Prose/Org: wrap at word boundaries.
(add-hook 'prog-mode-hook (lambda () (setq-local truncate-lines t)))
(add-hook 'text-mode-hook #'visual-line-mode)

(global-auto-revert-mode 1)
(save-place-mode 1)
(recentf-mode 1)
(savehist-mode 1)

;; ;; better completion in cmd line
;; (fido-vertical-mode 1)

;; Separate system clipboard from the kill ring (like Vim's "+ register)
;;   "+y / "+p in Evil, or C-S-c / C-S-v anywhere
(setq select-enable-clipboard nil)
(general-define-key
 "C-S-c" #'clipboard-kill-ring-save
 "C-S-x" #'clipboard-kill-region
 "C-S-v" #'clipboard-yank
 "s-c"   #'clipboard-kill-ring-save
 "s-x"   #'clipboard-kill-region
 "s-v"   #'clipboard-yank)

;; ESC quits the minibuffer, like it does everywhere else in Vim
(general-define-key
 :keymaps '(minibuffer-local-map
            minibuffer-local-ns-map
            minibuffer-local-completion-map
            minibuffer-local-must-match-map
            minibuffer-local-isearch-map)
 [escape] #'minibuffer-keyboard-quit)

;;; ------------------------------------------------------------
;;; Theme (follows the OS dark/light setting)
;;; ------------------------------------------------------------
(use-package tokyonight-themes
  :vc (:url "https://github.com/xuchengpeng/tokyonight-themes")
  :config
  (defun my/get-system-color-scheme ()
    "Return `dark' or `light' based on the OS color-scheme setting."
    (cond
     ;; Linux (GNOME via dconf)
     ((and (eq system-type 'gnu/linux) (executable-find "dconf"))
      (let ((scheme (string-trim
                     (shell-command-to-string
                      "dconf read /org/gnome/desktop/interface/color-scheme"))))
        (if (string-match-p "light" scheme) 'light 'dark)))
     ;; Windows (registry: AppsUseLightTheme)
     ((eq system-type 'windows-nt)
      (let ((value (string-trim
                    (shell-command-to-string
                     "powershell -NoProfile -Command \"(Get-ItemProperty -Path 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize' -Name AppsUseLightTheme).AppsUseLightTheme\""))))
        (if (string= value "0") 'dark 'light)))
     (t 'dark)))
  (pcase (my/get-system-color-scheme)
    ('dark  (load-theme 'tokyonight-night :no-confirm))
    ('light (load-theme 'tokyonight-day   :no-confirm))))

;; (use-package nord-theme
;;   :config
;;   (load-theme 'nord :no-confirm))

;;; ------------------------------------------------------------
;;; Magit
;;; ------------------------------------------------------------
;; The Evil leader bindings below (SPC g ...) depend on this.
(use-package magit
  :commands (magit-status magit-dispatch magit-file-dispatch)
  :general
  ("M-G" #'magit-status)
  :custom
  (magit-display-buffer-function #'magit-display-buffer-same-window-except-diff-v1))

;;; ------------------------------------------------------------
;;; Evil (Vim emulation)
;;; ------------------------------------------------------------
(use-package evil
  :init
  ;; These MUST be set before Evil loads
  (setq evil-want-integration t
        evil-want-keybinding nil          ; evil-collection handles other modes
        evil-want-C-u-scroll t            ; C-u scrolls up like Vim
        ;; evil-want-C-i-jump nil         ; keep TAB working in terminal/Org
        evil-want-Y-yank-to-eol t         ; Y = y$
        evil-want-fine-undo t
        evil-undo-system 'undo-redo       ; u / C-r
        evil-respect-visual-line-mode t   ; j/k move by screen line when wrapped
        evil-split-window-below t
        evil-vsplit-window-right t
        evil-search-module 'evil-search   ; / ? n N with :s-style regexps
        evil-ex-search-highlight-all t
        evil-shift-width 2
        ;; guicursor: block in normal, bar in insert, hbar in replace/visual
        evil-normal-state-cursor 'box
        evil-insert-state-cursor 'bar
        evil-replace-state-cursor 'hbar
        evil-visual-state-cursor 'box
        evil-operator-state-cursor 'hbar)
  :config
  (evil-mode 1)
  (general-define-key
   :keymaps 'evil-normal-state-map
   ;; Evil binds C-. to `evil-repeat-pop', which would shadow
   ;; multiple-cursors' C-. binding. Let the global binding through.
   "C-." nil
   ;; fzf-lua: M-. files, M-, buffers, M-/ grep
   "M-." #'my/find-files
   "M-," #'consult-buffer
   "M-/" #'consult-ripgrep
   ;; `-` / M-e opens the file's directory (dired instead of :e %:h)
   "-"   #'dired-jump
   "M-e" #'dired-jump
   ;; <escape> (= C-[) clears evil-mc cursors first, then the search
   ;; highlight, like the nvim `<C-[>' MultiCursor.clear mapping.
   "<escape>" #'my/escape)

  ;; C-/ toggles comments, like `gcc`
  (general-define-key
   :states '(normal visual insert)
   "C-/" #'comment-line))

;; Evil keybindings for Magit, Dired, help buffers, Vertico, etc.
(use-package evil-collection
  :after evil
  :config
  (evil-collection-init))

;; ys / cs / ds for surrounding pairs
(use-package evil-surround
  :after evil
  :config
  (global-evil-surround-mode 1))

;; gc / gcc to comment
(use-package evil-commentary
  :after evil
  :config
  (evil-commentary-mode 1))

(use-package vertico
  :init
  (vertico-mode 1)
  :general
  (:keymaps 'vertico-map
            "C-n" #'vertico-next
            "C-p" #'vertico-previous))

(use-package orderless
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles basic partial-completion)))))

(use-package marginalia
  :init
  (marginalia-mode 1))

;;; ------------------------------------------------------------
;;; Consult (the fzf-lua equivalent)
;;; ------------------------------------------------------------
(use-package consult
  :custom
  (xref-show-xrefs-function #'consult-xref)
  (xref-show-definitions-function #'consult-xref))

(defun my/find-files ()
  "Recursive file finder, like `FzfLua files'."
  (interactive)
  (if (executable-find "fd")
      (consult-fd default-directory)
    (consult-find default-directory)))

;;; ------------------------------------------------------------
;;; Editing helpers
;;; ------------------------------------------------------------
;; C-S-j / C-S-k move the line (or selection), like mini.move / `:m +1`
(use-package move-text
  :general
  (:states '(normal visual)
           "C-S-j" #'move-text-down
           "C-S-k" #'move-text-up))

;; C-, duplicate the line, like `:t.`
(general-define-key
 :states '(normal insert)
 "C-," #'duplicate-dwim)


;; ;; M-j / M-k walk the compile/grep results, like :cnext / :cprevious
;; (general-define-key
;;  "M-j" #'next-error
;;  "M-k" #'previous-error)

;;; ------------------------------------------------------------
;;; Multiple cursors
;;; ------------------------------------------------------------
;; Two flavours, one per editing style:
;;   - Emacs state (C-z): `multiple-cursors' (bindings from rexim/tsoding)
;;   - Normal/visual state: `evil-mc', bindings mirroring

;; Emacs mode. Bound only in the Emacs state so normal/insert keep their
;; own C-, (duplicate-dwim) and C-n/C-p.
(use-package multiple-cursors
  :general
  (:states 'emacs
           "C-;"     #'mc/edit-lines
           "C->"     #'mc/mark-next-like-this
           "C-<"     #'mc/mark-previous-like-this
           "C-S-d" #'mc/mark-all-like-this
           "C-\""     #'mc/skip-to-next-like-this
           "C-:"     #'mc/skip-to-previous-like-this))

;; Vim mode. Like the nvim module, a cursor added with M-q stays put
;; (cursors are frozen) so you can walk to the next spot; C-m toggles the
;; lock, and entering insert state unlocks them so the edit is mirrored.
(use-package evil-mc
  :after evil
  :config
  (global-evil-mc-mode 1)

  (defun my/evil-mc-toggle-cursor ()
    "Add a cursor at point, or remove the one already there."
    (interactive)
    (if (evil-mc-undo-cursor-at-pos (point))
        (unless (evil-mc-has-cursors-p) (evil-mc-resume-cursors))
      (evil-mc-make-cursor-here)
      (evil-mc-pause-cursors)))

  (defun my/evil-mc-toggle-lock ()
    "Freeze or unfreeze the fake cursors."
    (interactive)
    (if (evil-mc-frozen-p)
        (progn (evil-mc-resume-cursors) (message "Cursors: unlocked"))
      (evil-mc-pause-cursors)
      (message "Cursors: locked")))

  (defun my/evil-mc-align ()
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

  (add-hook 'evil-insert-state-entry-hook
            (lambda () (when (evil-mc-has-cursors-p) (evil-mc-resume-cursors))))

  (evil-ex-define-cmd "MultiCursorAlign" #'my/evil-mc-align)

  (general-define-key
   :states '(normal visual)
   :keymaps 'evil-mc-key-map
   "M-q"   #'my/evil-mc-toggle-cursor             ; add/remove cursor
   "C-S-d" #'evil-mc-make-all-cursors             ; expand search
   "C-n"   #'evil-mc-make-and-goto-next-match     ; add match next
   "C-p"   #'evil-mc-make-and-goto-prev-match     ; add match previous
   "M-n"   #'evil-mc-skip-and-goto-next-match     ; skip match next
   "M-p"   #'evil-mc-skip-and-goto-prev-match     ; skip match previous
   "<C-m>" #'my/evil-mc-toggle-lock)              ; toggle lock cursor
  (general-define-key
   :states 'normal
   :keymaps 'evil-mc-key-map
   "C-j" #'evil-mc-make-cursor-move-next-line   ; add below
   "C-k" #'evil-mc-make-cursor-move-prev-line)) ; add above

(defun my/escape ()
  "Clear evil-mc cursors if there are any, otherwise the search highlight."
  (interactive)
  (if (bound-and-true-p evil-mc-cursor-list)
      (evil-mc-undo-all-cursors)
    (evil-ex-nohighlight)))

;; GUI only: tell C-m apart from RET so it can be bound on its own. When
;; nothing binds <C-m>, it falls back to RET.
;; Also make C-[ act as the <escape> key. GUI Emacs reads C-[ as a raw ESC,
;; which is the meta prefix, so it would wait for another key instead of
;; running `my/escape'. Where nothing binds <escape>, it falls back to ESC.
;; (In a terminal, evil-esc-mode already turns a lone ESC into <escape>.)
(defun my/distinguish-keys (&optional frame)
  (with-selected-frame (or frame (selected-frame))
    (when (display-graphic-p)
      (define-key input-decode-map [?\C-m] [C-m])
      (define-key local-function-key-map [C-m] (kbd "RET"))
      (define-key input-decode-map [?\C-\[] [escape]))))
(add-hook 'after-make-frame-functions #'my/distinguish-keys)
(my/distinguish-keys)

;;; ------------------------------------------------------------
;;; Org
;;; ------------------------------------------------------------
;; Org is built in; no need to pin/pull it from ELPA.
(use-package org
  :ensure nil
  :config
  (setq org-directory "~/Notes"
        org-agenda-files '("~/Notes")))

(use-package evil-org
  :after org

  :hook (org-mode . evil-org-mode)
  :config
  (require 'evil-org-agenda)
  (evil-org-agenda-set-keys))

;;; ------------------------------------------------------------
;;; Compile
;;; ------------------------------------------------------------
(general-define-key
 "M-C"   #'compile
 "M-RET" #'recompile)

;;; ------------------------------------------------------------
;;; Completion (company) + LSP (eglot)
;;; ------------------------------------------------------------
(use-package company
  :demand t
  :custom
  (company-idle-delay 0.2)
  (company-minimum-prefix-length 1)
  (company-tooltip-limit 12)
  (company-selection-wrap-around t)
  (company-dabbrev-downcase nil)          ; keep original case
  (company-dabbrev-ignore-case nil)
  :general
  (:keymaps 'company-active-map
            "C-n"      #'company-select-next
            "C-p"      #'company-select-previous
            "TAB"      #'company-complete-selection
            "<tab>"    #'company-complete-selection
            "RET"      nil                ; RET still inserts a newline
            "<return>" nil
            "C-g"      #'company-abort)
  :config
  (global-company-mode 1))

(use-package eglot
  :ensure nil                             ; built in since Emacs 29
  :custom
  (eglot-autoshutdown t)                  ; kill server when last buffer closes
  (eglot-sync-connect nil)                ; don't block while the server starts
  (eglot-extend-to-xref t)
  :config
  ;; Eglot feeds company through completion-at-point, nothing extra needed.
  ;; Optional: quieter, less flickery UI
  (setq eglot-events-buffer-config '(:size 0 :format short))
  ;;(setq eldoc-echo-area-use-multiline-p nil)
  ;; (add-to-list 'eglot-ignored-server-capabilities :hoverProvider)
  ;;(add-to-list 'eglot-stay-out-of '(flymake)) ; remove this line if you want flymake diagnostics
  )

;; Start eglot automatically in these modes (the *-ts-modes are what
;; treesit-auto remaps to). Add or remove as you need.
(dolist (hook '(c-ts-mode-hook c++-ts-mode-hook
                               python-ts-mode-hook
                               go-ts-mode-hook
                               rust-ts-mode-hook
                               js-ts-mode-hook typescript-ts-mode-hook tsx-ts-mode-hook
                               css-ts-mode-hook html-ts-mode-hook json-ts-mode-hook
                               bash-ts-mode-hook
                               c-mode-hook c++-mode-hook python-mode-hook
                               go-mode-hook rust-mode-hook))
  (add-hook hook #'eglot-ensure))

;;; ------------------------------------------------------------
;;; Tree-sitter
;;; ------------------------------------------------------------
;; Highlight more detail (default is 3; max is 4)
(setq treesit-font-lock-level 4)

;; Remaps foo-mode -> foo-ts-mode and offers to download missing grammars
;; (needs a C compiler, e.g. gcc/cc, on PATH).
(use-package treesit-auto
  :custom
  (treesit-auto-install 'prompt)   ; or t to install without asking
  :config
  (treesit-auto-add-to-auto-mode-alist 'all)
  (global-treesit-auto-mode 1))

;;; ------------------------------------------------------------
;;; Code folding
;;; ------------------------------------------------------------
;; Tree-sitter-aware folding in *-ts-modes
(use-package treesit-fold
  :vc (:url "https://github.com/emacs-tree-sitter/treesit-fold"))

;; In tree-sitter buffers use treesit-fold; elsewhere fall back to
;; hideshow (Evil's za/zo/zc/zR/zM already work with hs-minor-mode).
(defun my/setup-folding ()
  (if (and (fboundp 'treesit-parser-list) (treesit-parser-list))
      (progn
        (treesit-fold-mode 1)
        (general-define-key
         :states 'normal
         :keymaps 'local
         "za" #'treesit-fold-toggle
         "zo" #'treesit-fold-open
         "zc" #'treesit-fold-close
         "zR" #'treesit-fold-open-all
         "zM" #'treesit-fold-close-all))
    (hs-minor-mode 1)))
(add-hook 'prog-mode-hook #'my/setup-folding)

;;; ------------------------------------------------------------
;;; Ghostel
;;; ------------------------------------------------------------
(use-package ghostel
  :ensure t
  :general
  ("M-m" nil
   "M-m M-n" #'ghostel-new
   "M-m M-c" #'ghostel-compile
   "M-m M-r" #'ghostel-recompile))

;;; ------------------------------------------------------------
;;; Leader key (SPC) — which-key is built in since Emacs 30
;;; ------------------------------------------------------------
(setq which-key-idle-delay 0.4)          ; like timeoutlen=400
(if (fboundp 'which-key-mode)
    (which-key-mode 1)
  (use-package which-key :config (which-key-mode 1)))

;; SPC in normal/visual/motion, M-SPC everywhere (including insert and
;; emacs states, where a plain SPC must still type a space).
(general-create-definer my/leader
  :states '(normal visual motion insert emacs)
  :keymaps 'override
  :prefix "SPC"
  :global-prefix "M-SPC")

(my/leader
  ":"   '(execute-extended-command :which-key "M-x")
  ;; "x"   '(Control-X-prefix :which-key "C-x")

  "/"   '(consult-ripgrep :which-key "grep")

  ;; files
  "SPC" '(my/find-files :which-key "live find files")
  "."   '(find-file :which-key "find file")
  "f"   '(:ignore t :which-key "file")
  "ff"  '(my/find-files :which-key "find files")
  "fg"  '(project-find-file :which-key "git/project files")
  "fr"  '(consult-recent-file :which-key "recent files")
  "fo"  '(consult-recent-file :which-key "old files")
  "fd"  '(dired-jump :which-key "dired here")
  "fn"  '(evil-buffer-new :which-key "new buffer")
  "fs"  '(save-buffer :which-key "save")
  "fc"  `(,(lambda () (interactive) (consult-fd user-emacs-directory)) :which-key "config files")
  "fC"  `(,(lambda () (interactive) (find-file user-init-file)) :which-key "edit init.el")

  ;; buffers
  ","  '(consult-buffer :which-key "buffer switch")
  "b"  '(:ignore t :which-key "buffer")
  "bb" '(consult-buffer :which-key "switch")
  "ba" '(mode-line-other-buffer :which-key "alternate")
  "bd" '(kill-current-buffer :which-key "kill")
  "bD" '(kill-some-buffers :which-key "kill many")
  "bn" '(next-buffer :which-key "next")
  "bp" '(previous-buffer :which-key "previous")

  ;; search (fzf-lua <leader>s...)
  "s"  '(:ignore t :which-key "search")
  "sb" '(consult-line :which-key "buffer lines")
  "sg" '(consult-ripgrep :which-key "grep")
  "sw" `(,(lambda () (interactive)
            (consult-ripgrep nil (thing-at-point 'symbol)))
         :which-key "grep word")
  "ss"  '(consult-imenu :which-key "symbols")
  "sS"  '(consult-imenu-multi :which-key "symbols (all buffers)")
  "sm"  '(consult-mark :which-key "marks")
  "sj"  '(consult-global-mark :which-key "jumps")
  "s\"" '(consult-yank-pop :which-key "registers")
  "sc"  '(consult-complex-command :which-key "command history")
  "sd"  '(consult-flymake :which-key "diagnostics")
  "sh"  '(consult-info :which-key "help/info")
  "sk"  '(describe-bindings :which-key "keymaps")
  "sM"  '(consult-man :which-key "man pages")
  "sq"  '(consult-compile-error :which-key "compile errors")

  ;; replace (<leader>r...)
  "r"  '(:ignore t :which-key "replace")
  "rr" '(query-replace :which-key "replace")
  "rg" '(query-replace-regexp :which-key "replace regexp")
  "rw" `(,(lambda () (interactive)
            (let ((w (thing-at-point 'symbol t)))
              (save-excursion
                (goto-char (point-min))
                (query-replace w (read-string (format "Replace %s with: " w))))))
         :which-key "replace word")

  ;; align (mini.align)
  "a"  '(align-regexp :which-key "align")

  ;; quickfix ~ compilation/grep results
  "q"  '(:ignore t :which-key "quickfix/quit")
  "qn" '(next-error :which-key "next")
  "qp" '(previous-error :which-key "previous")
  "qq" '(save-buffers-kill-terminal :which-key "quit")

  ;; tabs (<leader><Tab>...)
  "TAB"     '(:ignore t :which-key "tabs")
  "TAB TAB" '(tab-new :which-key "new tab")
  "TAB c"   '(tab-close :which-key "close")
  "TAB o"   '(tab-close-other :which-key "close others")
  "TAB n"   '(tab-next :which-key "next")
  "TAB p"   '(tab-previous :which-key "previous")

  ;; cd (<leader>z...)
  "z"  '(:ignore t :which-key "cd")
  "zc" '(cd :which-key "cd")
  "zf" `(,(lambda () (interactive)
            (when buffer-file-name
              (cd (file-name-directory buffer-file-name))
              (message "cwd: %s" default-directory)))
         :which-key "cd to file dir")

  ;; windows (C-w also works natively through Evil)
  "w"  '(:ignore t :which-key "window")
  "ws" '(evil-window-split :which-key "split below")
  "wv" '(evil-window-vsplit :which-key "split right")
  "wd" '(evil-window-delete :which-key "delete")
  "wo" '(delete-other-windows :which-key "only this")

  ;; git
  "g"  '(:ignore t :which-key "git")
  "gg" '(magit-status :which-key "status")
  "gs" '(magit-status :which-key "status")
  "gl" '(magit-log-current :which-key "log")
  "gd" '(magit-diff-unstaged :which-key "diff")
  "gS" '(magit-stash :which-key "stash")
  "ga" '(magit-stage-buffer-file :which-key "add file")
  "gb" '(magit-blame :which-key "blame")
  "gf" '(magit-file-dispatch :which-key "file actions")

  ;; code
  "c"  '(:ignore t :which-key "compile")
  "cc" '(compile :which-key "compile")
  "cr" '(recompile :which-key "recompile")
  "cm" '(compile :which-key "make")
  "ca" '(eglot-code-actions :which-key "code actions")
  "cR" '(eglot-rename :which-key "rename")
  "cf" '(eglot-format :which-key "format")
  "cF" '(eglot-format-buffer :which-key "format buffer")
  "ce" '(eldoc-doc-buffer :which-key "doc")
  ;; lsp
  "cl"  '(:ignore t :which-key "lsp")
  "clr" '(eglot-reconnect :which-key "reconnect")
  "cls" '(eglot :which-key "start")
  "clq" '(eglot-shutdown :which-key "shutdown")
  "cle" '(flymake-show-buffer-diagnostics :which-key "diagnostics")

  ;; org
  "o"  '(:ignore t :which-key "org")
  "oa" '(org-agenda :which-key "agenda")
  "oc" '(org-capture :which-key "capture")
  ;; Notes
  "n"  '(:ignore t :which-key "notes")
  "nd" `(,(lambda ()
            "Find Today Daily Note"
            (interactive)
            (find-file (format "~/Notes/DailyNotes/%s.org" (format-time-string "%Y-%m-%d"))))
         :which-key "today notes")

  "ng"  '(:ignore t :which-key "git")
  "ngc" `(,(lambda()
             "Commit all changes in ~/Notes"
             (interactive)
             (shell-command
              (format "git -C ~/Notes commit -m \'%s\' --all"
                      (format-time-string "%Y-%m-%d %H:%M:%S"))))
          :which-key "commit all changes")
  ;; TODO: add git push/pull

  ;; help
  "h"  '(:ignore t :which-key "help")
  "hf" '(describe-function :which-key "function")
  "hv" '(describe-variable :which-key "variable")
  "hk" '(describe-key :which-key "key")

  ;; ui
  "u"  '(:ignore t :which-key "ui")
  "uC" '(consult-theme :which-key "themes")
  "ul" '(display-line-numbers-mode :which-key "line numbers")
  "un" `(,(lambda () (interactive)
            (setq-local display-line-numbers
                        (if (eq display-line-numbers 'relative) t 'relative)))
         :which-key "relative numbers")
  "uw" '(visual-line-mode :which-key "wrap")
  "us" '(flyspell-mode :which-key "spell"))

;; ]<Tab> / [<Tab> switch tabs, like the nvim mappings
(general-define-key
 :states 'normal
 "] TAB" #'tab-next
 "[ TAB" #'tab-previous)

;; (require 'wm)
;; (require 'tatr)

;;; init.el ends here

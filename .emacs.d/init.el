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
(add-hook 'org-mode-hook #'variable-pitch-mode)

;;; ------------------------------------------------------------
;;; Editing defaults (Vim-ish)
;;; ------------------------------------------------------------
(setq-default indent-tabs-mode nil
              tab-width 4)

;; Keep context around the cursor, like `set scrolloff=8`
(setq scroll-margin 0
      scroll-conservatively 101
      scroll-preserve-screen-position t)

(setq display-line-numbers-type t)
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
;; (use-package tokyonight-themes
;;   :vc (:url "https://github.com/xuchengpeng/tokyonight-themes")
;;   :config
;;   (defun my/get-system-color-scheme ()
;;     "Return `dark' or `light' based on the OS color-scheme setting."
;;     (cond
;;      ;; Linux (GNOME via dconf)
;;      ((and (eq system-type 'gnu/linux) (executable-find "dconf"))
;;       (let ((scheme (string-trim
;;                      (shell-command-to-string
;;                       "dconf read /org/gnome/desktop/interface/color-scheme"))))
;;         (if (string-match-p "light" scheme) 'light 'dark)))
;;      ;; Windows (registry: AppsUseLightTheme)
;;      ((eq system-type 'windows-nt)
;;       (let ((value (string-trim
;;                     (shell-command-to-string
;;                      "powershell -NoProfile -Command \"(Get-ItemProperty -Path 'HKCU:\\Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize' -Name AppsUseLightTheme).AppsUseLightTheme\""))))
;;         (if (string= value "0") 'dark 'light)))
;;      (t 'dark)))

;;   (pcase (my/get-system-color-scheme)
(use-package nord-theme
              :config
  (load-theme 'nord :no-confirm))

;;     ('dark  (load-theme 'tokyonight-night :no-confirm))
;;     ('light (load-theme 'tokyonight-day   :no-confirm))))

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
        evil-want-C-i-jump nil            ; keep TAB working in terminal/Org
        evil-want-Y-yank-to-eol t         ; Y = y$
        evil-want-fine-undo t
        evil-undo-system 'undo-redo       ; u / C-r
        evil-respect-visual-line-mode t   ; j/k move by screen line when wrapped
        evil-split-window-below t
        evil-vsplit-window-right t
        evil-search-module 'evil-search   ; / ? n N with :s-style regexps
        evil-ex-search-highlight-all t
        evil-shift-width 4)
  :config
  (evil-mode 1)
  (general-define-key
   :keymaps 'evil-normal-state-map
   ;; Evil binds C-. to `evil-repeat-pop', which would shadow
   ;; multiple-cursors' C-. binding. Let the global binding through.
   "C-." nil
   "M-." #'find-file
   "M-," #'switch-to-buffer
   "<escape>" #'evil-ex-nohighlight))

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

;; ;;; ------------------------------------------------------------
;; ;;; Editing helpers
;; ;;; ------------------------------------------------------------
;; ;; note: from rexim/tsoding
;; (use-package multiple-cursors
;;   :general
;;   ("C-;"     #'mc/edit-lines
;;    "C-."     #'mc/mark-next-like-this
;;    "C-,"     #'mc/mark-previous-like-this
;;    "C-x C-<" #'mc/mark-all-like-this
;;    "M-n"     #'mc/skip-to-next-like-this
;;    "M-p"     #'mc/skip-to-previous-like-this))

;; (use-package move-text
;;   :general
;;   ("M-K" #'move-text-up
;;    "M-J" #'move-text-down)
;;   ;; Visual mode: J / K move the selection (note: overrides Vim's J = join)
;;   (:states 'visual
;;    "J" #'move-text-down
;;    "K" #'move-text-up))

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
   "SPC" '(execute-extended-command :which-key "M-x")
  ":"   '(execute-extended-command :which-key "M-x")
  "x"   '(Control-X-prefix :which-key "C-x")

  ;; files
  "."  '(find-file :which-key "find file")
  "f"  '(:ignore t :which-key "file")
  "ff" '(find-file :which-key "find file")
  "fr" '(recentf-open :which-key "recent files")
  "fs" '(save-buffer :which-key "save")
  "fe" `(,(lambda () (interactive) (find-file user-init-file))
         :which-key "edit init.el")

  ;; buffers
  "," '(switch-to-buffer :which-key "buffer switch")
  "b"  '(:ignore t :which-key "buffer")
  "bb" '(switch-to-buffer :which-key "switch")
  "bd" '(kill-current-buffer :which-key "kill")
  "bn" '(next-buffer :which-key "next")
  "bp" '(previous-buffer :which-key "previous")

  ;; windows (C-w also works natively through Evil)
  "w"  '(:ignore t :which-key "window")
  "ws" '(evil-window-split :which-key "split below")
  "wv" '(evil-window-vsplit :which-key "split right")
  "wd" '(evil-window-delete :which-key "delete")
  "wo" '(delete-other-windows :which-key "only this")

  ;; git
  "g"  '(:ignore t :which-key "git")
  "gg" '(magit-status :which-key "status")
  "gl" '(magit-log-current :which-key "log")
  "gb" '(magit-blame :which-key "blame")
  "gf" '(magit-file-dispatch :which-key "file actions")

  ;; code
  "c"  '(:ignore t :which-key "compile")
  "cc" '(compile :which-key "compile")
  "cr" '(recompile :which-key "recompile")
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

  ;; help
  "h"  '(:ignore t :which-key "help")
  "hf" '(describe-function :which-key "function")
  "hv" '(describe-variable :which-key "variable")
  "hk" '(describe-key :which-key "key")

  ;; ui
  "u"  '(:ignore t :which-key "ui")
  "uC" '(load-theme :which-key "themes"))

;;; init.el ends here

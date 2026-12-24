;;; exwm.el --- EXWM setup -*- lexical-binding: t; -*-
;;
;; Loaded by config.el. Plain Emacs Lisp only: no Doom macros here.
;;
;; Nothing in this file runs until EXWM is loaded. The X session
;; (nixos/modules/nixos/desktop/x11.nix) loads it after the init file with
;;   (require 'exwm) (exwm-wm-mode 1)
;; so Emacs keeps behaving normally under niri or any other window manager.
;;
;; Keys follow the awesome and niri configs (s = Super). `s-?' lists them.
;;
;;   s-RET        terminal (kitty)       s-d, s-/     app launcher (rofi)
;;   s-r          run a shell command    s-C-w        switch to an X window
;;   s-j / s-k    focus next / previous window
;;   s-J / s-K    swap with next / previous window
;;   s-h / s-l    narrower / wider       s-- / s-=    shorter / taller
;;   s-\ / s-|    split right / below    s-q          close the split (delete-window)
;;   s-C          close window (kill the buffer, close the split)
;;   s-f          maximize (toggle)      s-F          fullscreen (toggle)
;;   s-g          floating (toggle)      s-i          char/line input mode (toggle)
;;   s-ESC        reset (line mode, leave fullscreen)
;;   s-e          edit the focused text field in an Emacs buffer (exwm-edit)
;;   s-1..s-0     workspace 1..10        s-!..s-)     move window to workspace 1..10
;;   s-[ / s-]    previous / next workspace
;;   s-{ / s-}    move window to previous / next workspace
;;   s-TAB        pick a workspace       M-TAB        previous buffer
;;   s-, / s-.    focus previous / next monitor
;;   s-< / s->    move window to previous / next monitor
;;   s-;          emoji picker           s-S          screenshot (flameshot)
;;   s-p          monitors menu          s-C-b        toggle dark mode
;;   s-C-v / s-C-i  audio output / input s-C-x        power menu
;;   s-Q          quit EXWM (asks first)
;;   media, volume and brightness keys as in i3/awesome
;;
;; In X windows (line mode) s-c / s-x / s-v send C-c / C-x / C-v, like the
;; i3 config does with xdotool. With exwm-evil, ESC stays in Emacs (to leave
;; insert state): `g e' in normal state sends a real ESC to the app.
;;
;; s-!..s-) and s-{ s-} s-< s-> s-? are the shifted keys of a US layout; X
;; sends the shifted symbol, not "S-1".

(defgroup +exwm nil
  "Personal EXWM setup."
  :group 'exwm)

(defcustom +exwm-terminal "kitty"
  "Terminal started with s-RET."
  :type 'string)

(defcustom +exwm-terminal-classes '("kitty" "Alacritty" "org.wezfurlong.wezterm" "fzf-menu")
  "X classes that get every key (char mode) and no Evil emulation."
  :type '(repeat string))

(defcustom +exwm-browser-classes '("firefox" "Firefox" "zen" "zen-beta" "zen-alpha")
  "X classes that get `exwm-firefox-evil-mode' instead of `exwm-evil-mode'."
  :type '(repeat string))

;;; Commands

(defun +exwm-spawn (command)
  "Return an interactive command that runs shell COMMAND detached."
  (lambda ()
    (interactive)
    (start-process-shell-command command nil command)))

(defun +exwm-run (command)
  "Run shell COMMAND detached."
  (interactive (list (read-shell-command "Run: ")))
  (start-process-shell-command command nil command))

(defun +exwm-x-buffer-p (&optional buffer)
  "Non-nil if BUFFER (default: current) shows an X window."
  (eq (buffer-local-value 'major-mode (or buffer (current-buffer))) 'exwm-mode))

(defun +exwm-switch-window ()
  "Switch to an X window, on whatever workspace it is."
  (interactive)
  (let ((names (mapcar #'buffer-name (seq-filter #'+exwm-x-buffer-p (buffer-list)))))
    (unless names
      (user-error "No X windows"))
    (exwm-workspace-switch-to-buffer (completing-read "Window: " names nil t))))

(defun +exwm-close-window ()
  "Close the window: kill its buffer (closing the X app), then the split."
  (interactive)
  (let ((window (selected-window)))
    (kill-buffer (current-buffer))
    (when (and (window-live-p window) (not (one-window-p)))
      (delete-window window))))

(defun +exwm-swap-window (direction)
  "Swap the selected window with the next (DIRECTION 1) or previous (-1) one."
  (let ((other (if (> direction 0) (next-window nil 'nomini) (previous-window nil 'nomini))))
    (unless (eq other (selected-window))
      (window-swap-states nil other)
      (select-window other))))

(defun +exwm-toggle-maximize ()
  "Show only the selected window, or restore the windows from before."
  (interactive)
  (let ((saved (frame-parameter nil '+exwm-saved-windows)))
    (if (and saved (one-window-p))
        (progn (set-window-configuration saved)
               (set-frame-parameter nil '+exwm-saved-windows nil))
      (set-frame-parameter nil '+exwm-saved-windows (current-window-configuration))
      (delete-other-windows))))

(defun +exwm-toggle-fullscreen ()
  "Fullscreen the X window, or the Emacs frame in an Emacs buffer."
  (interactive)
  (if (+exwm-x-buffer-p)
      (exwm-layout-toggle-fullscreen)
    (toggle-frame-fullscreen)))

(defun +exwm-workspace-index (offset)
  "Index of the workspace OFFSET away from the current one, wrapping around."
  (mod (+ exwm-workspace-current-index offset) (length exwm-workspace--list)))

(defun +exwm-move-to-workspace (frame-or-index)
  "Move the current buffer to workspace FRAME-OR-INDEX and follow it."
  (if (+exwm-x-buffer-p)
      (exwm-workspace-move-window frame-or-index)
    (let ((buffer (current-buffer)))
      (unless (one-window-p)
        (delete-window))
      (exwm-workspace-switch-create frame-or-index)
      (switch-to-buffer buffer)))
  (exwm-workspace-switch-create frame-or-index))

(defun +exwm-other-monitor (direction)
  "Workspace shown on the next (DIRECTION 1) or previous (-1) monitor."
  (let* ((visible (seq-filter #'exwm-workspace--active-p exwm-workspace--list))
         (pos (or (seq-position visible exwm-workspace--current) 0)))
    (when (cdr visible)
      (nth (mod (+ pos direction) (length visible)) visible))))

(defun +exwm-focus-monitor (direction)
  "Focus the next (DIRECTION 1) or previous (-1) monitor."
  (let ((frame (+exwm-other-monitor direction)))
    (if frame (exwm-workspace-switch frame) (message "Only one monitor"))))

(defun +exwm-move-to-monitor (direction)
  "Move the current buffer to the next (DIRECTION 1) or previous (-1) monitor."
  (let ((frame (+exwm-other-monitor direction)))
    (if frame (+exwm-move-to-workspace frame) (message "Only one monitor"))))

(declare-function exwm-edit--compose "exwm-edit")

(defun +exwm-edit ()
  "Edit the focused text field of an X app in an Emacs buffer."
  (interactive)
  (unless (require 'exwm-edit nil t)
    (user-error "exwm-edit is not installed"))
  (exwm-edit--compose))

(defun +exwm-quit ()
  "Quit Emacs, ending the EXWM session."
  (interactive)
  (when (yes-or-no-p "Quit EXWM? ")
    (save-buffers-kill-emacs)))

;;; Keys

(defun +exwm-cmd (fn &rest args)
  "Return an interactive command calling FN with ARGS."
  (lambda () (interactive) (apply fn args)))

(defvar +exwm-keys
  `(;; Launchers
    ("s-<return>" "Terminal" ,(+exwm-spawn +exwm-terminal))
    ("s-d" "App launcher" ,(+exwm-spawn "rofi -show drun"))
    ("s-/" "App launcher" ,(+exwm-spawn "rofi -show drun"))
    ("s-r" "Run a shell command" +exwm-run)
    ("s-C-w" "Switch to an X window" +exwm-switch-window)
    ("s-;" "Emoji picker" ,(+exwm-spawn "fzf-emoji.sh"))
    ("s-S" "Screenshot" ,(+exwm-spawn "flameshot gui"))
    ("s-p" "Monitors menu" ,(+exwm-spawn "fzf-xrandr-monitor.sh"))
    ("s-C-b" "Toggle dark mode" ,(+exwm-spawn "toggle-dark-mode.sh"))
    ("s-C-v" "Audio output" ,(+exwm-spawn "fzf-sound.sh"))
    ("s-C-i" "Audio input" ,(+exwm-spawn "fzf-sound.sh --input"))
    ("s-C-x" "Power menu" ,(+exwm-spawn "fzf-power.sh"))
    ;; Windows
    ("s-j" "Focus next window" ,(+exwm-cmd #'other-window 1))
    ("s-k" "Focus previous window" ,(+exwm-cmd #'other-window -1))
    ("s-J" "Swap with next window" ,(+exwm-cmd #'+exwm-swap-window 1))
    ("s-K" "Swap with previous window" ,(+exwm-cmd #'+exwm-swap-window -1))
    ("s-h" "Narrower" ,(+exwm-cmd (lambda () (ignore-errors (shrink-window-horizontally 5)))))
    ("s-l" "Wider" ,(+exwm-cmd (lambda () (ignore-errors (enlarge-window-horizontally 5)))))
    ("s--" "Shorter" ,(+exwm-cmd (lambda () (ignore-errors (shrink-window 3)))))
    ("s-=" "Taller" ,(+exwm-cmd (lambda () (ignore-errors (enlarge-window 3)))))
    ("s-\\" "Split right" split-window-right)
    ("s-|" "Split below" split-window-below)
    ("s-q" "Close the split" delete-window)
    ("s-C" "Close window" +exwm-close-window)
    ("s-f" "Maximize (toggle)" +exwm-toggle-maximize)
    ("s-F" "Fullscreen (toggle)" +exwm-toggle-fullscreen)
    ("s-g" "Floating (toggle)" exwm-floating-toggle-floating)
    ("s-i" "Char/line input mode (toggle)" exwm-input-toggle-keyboard)
    ("s-<escape>" "Reset (line mode, leave fullscreen)" exwm-reset)
    ("s-e" "Edit the text field in Emacs" +exwm-edit)
    ("M-<tab>" "Previous buffer" mode-line-other-buffer)
    ;; Workspaces and monitors
    ("s-[" "Previous workspace" ,(+exwm-cmd (lambda () (exwm-workspace-switch (+exwm-workspace-index -1)))))
    ("s-]" "Next workspace" ,(+exwm-cmd (lambda () (exwm-workspace-switch (+exwm-workspace-index 1)))))
    ("s-{" "Move window to previous workspace" ,(+exwm-cmd (lambda () (+exwm-move-to-workspace (+exwm-workspace-index -1)))))
    ("s-}" "Move window to next workspace" ,(+exwm-cmd (lambda () (+exwm-move-to-workspace (+exwm-workspace-index 1)))))
    ("s-<tab>" "Pick a workspace" exwm-workspace-switch)
    ("s-," "Focus previous monitor" ,(+exwm-cmd #'+exwm-focus-monitor -1))
    ("s-." "Focus next monitor" ,(+exwm-cmd #'+exwm-focus-monitor 1))
    ("s-<" "Move window to previous monitor" ,(+exwm-cmd #'+exwm-move-to-monitor -1))
    ("s->" "Move window to next monitor" ,(+exwm-cmd #'+exwm-move-to-monitor 1))
    ;; Session
    ("s-?" "List these keys" +exwm-show-keys)
    ("s-Q" "Quit EXWM" +exwm-quit)
    ;; Media keys (same as i3/awesome)
    ("<XF86AudioRaiseVolume>" "Volume up" ,(+exwm-spawn "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+"))
    ("<XF86AudioLowerVolume>" "Volume down" ,(+exwm-spawn "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"))
    ("<XF86AudioMute>" "Mute" ,(+exwm-spawn "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))
    ("<XF86AudioMicMute>" "Mute microphone" ,(+exwm-spawn "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"))
    ("<XF86AudioNext>" "Next track" ,(+exwm-spawn "playerctl next"))
    ("<XF86AudioPrev>" "Previous track" ,(+exwm-spawn "playerctl previous"))
    ("<XF86AudioPlay>" "Play/pause" ,(+exwm-spawn "playerctl play-pause"))
    ("<XF86MonBrightnessUp>" "Brightness up" ,(+exwm-spawn "brightnessctl set 10%+"))
    ("<XF86MonBrightnessDown>" "Brightness down" ,(+exwm-spawn "brightnessctl set 10%-")))
  "Global EXWM keys: (KEY DESCRIPTION COMMAND). They work in X windows too.")

;; s-1..s-0 go to workspaces 1..10, the shifted digits move the window there
(dotimes (i 10)
  (let ((digit (number-to-string (mod (1+ i) 10)))
        (shifted (string (aref "!@#$%^&*()" i))))
    (setq +exwm-keys
          (append +exwm-keys
                  `((,(concat "s-" digit) ,(format "Workspace %d" (1+ i))
                     ,(+exwm-cmd #'exwm-workspace-switch-create i))
                    (,(concat "s-" shifted) ,(format "Move window to workspace %d" (1+ i))
                     ,(+exwm-cmd #'+exwm-move-to-workspace i)))))))

(defun +exwm-show-keys ()
  "List the global EXWM keys."
  (interactive)
  (with-help-window "*EXWM keys*"
    (dolist (entry +exwm-keys)
      (princ (format "%-26s %s\n" (car entry) (cadr entry))))))

;;; Setup, once EXWM is loaded

(with-eval-after-load 'exwm
  (setq exwm-workspace-number 4
        ;; Show workspaces as 1, 2, ... to match the s-1, s-2, ... keys
        exwm-workspace-index-map (lambda (i) (number-to-string (1+ i)))
        ;; Any buffer can be shown on any workspace
        exwm-workspace-show-all-buffers t
        exwm-layout-show-all-buffers t)

  ;; Global keys must be set before EXWM starts
  (setq exwm-input-global-keys
        (mapcar (lambda (entry) (cons (kbd (car entry)) (nth 2 entry))) +exwm-keys))

  ;; In X windows (line mode): s-c/s-x/s-v copy, cut and paste
  (setq exwm-input-simulation-keys
        `((,(kbd "s-c") . [?\C-c])
          (,(kbd "s-x") . [?\C-x])
          (,(kbd "s-v") . [?\C-v])))

  ;; Readable buffer names: "Class: title"
  (defun +exwm-rename-buffer-h ()
    (exwm-workspace-rename-buffer
     (format "%s: %s" exwm-class-name
             (truncate-string-to-width (or exwm-title "") 60 nil nil "…"))))
  (add-hook 'exwm-update-class-hook #'+exwm-rename-buffer-h)
  (add-hook 'exwm-update-title-hook #'+exwm-rename-buffer-h)

  ;; Terminals and the fzf menus (bin/fzf-menu) get every key; the menus
  ;; float in the middle like in the other window managers
  (setq exwm-manage-configurations
        `(((equal exwm-class-name "fzf-menu")
           floating t floating-mode-line nil width 900 height 520 char-mode t)
          ((member exwm-class-name ',+exwm-terminal-classes)
           char-mode t)
          ((member exwm-title '("Picture-in-Picture" "Picture in picture"))
           floating t floating-mode-line nil)))

  ;; Vim keys in X apps, when the packages are installed: exwm-firefox-evil
  ;; in browsers, exwm-evil elsewhere, nothing in terminals
  (when (require 'exwm-evil nil t)
    ;; ESC must reach Emacs to leave insert state, so it no longer reaches the
    ;; app: send a real one with `g e' in normal state. C-c goes to the app.
    (cl-pushnew 'escape exwm-input-prefix-keys)
    (define-key exwm-mode-map (kbd "C-c") nil)
    (evil-define-key 'normal exwm-evil-mode-map (kbd "g e")
      (lambda () (interactive) (exwm-evil-send-key 1 'escape))))
  (when (require 'exwm-firefox-evil nil t)
    (dolist (class +exwm-browser-classes)
      (add-to-list 'exwm-firefox-evil-firefox-class-name class)))
  (defun +exwm-evil-h ()
    (cond ((member exwm-class-name +exwm-terminal-classes))
          ((and (member exwm-class-name +exwm-browser-classes)
                (featurep 'exwm-firefox-evil))
           (exwm-firefox-evil-mode 1))
          ((featurep 'exwm-evil)
           (exwm-evil-mode 1))))
  (add-hook 'exwm-manage-finish-hook #'+exwm-evil-h)

  ;; Doom workspaces: keep X buffers in the current workspace's buffer list
  (defun +exwm-add-to-persp-h ()
    (when (and (bound-and-true-p persp-mode) (fboundp 'persp-add-buffer))
      (persp-add-buffer (current-buffer))))
  (add-hook 'exwm-manage-finish-hook #'+exwm-add-to-persp-h)

  ;; Multiple monitors. Pin workspaces to outputs here, e.g.
  ;;   (setq exwm-randr-workspace-monitor-plist '(3 "HDMI-1-0"))
  ;; puts workspace 4 on the external monitor (names from `xrandr').
  (require 'exwm-randr)
  (exwm-randr-mode 1)

  ;; Tray icons in the echo area, and a clock and battery in the mode line
  (require 'exwm-systemtray)
  (exwm-systemtray-mode 1)
  (display-time-mode 1)
  (when (and (require 'battery nil t) battery-status-function
             (directory-files "/sys/class/power_supply" nil "\\`BAT"))
    (display-battery-mode 1)))

;;; exwm.el ends here

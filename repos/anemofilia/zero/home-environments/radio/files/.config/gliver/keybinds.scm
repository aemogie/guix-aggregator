(use-modules
  #|gliver contrib keybindings|#
  #|G|# (gliver contrib keybindings gliver))

(keybindings-clear!)

;; top-map keys
(define-keys *top-map*
  ;; basics
  "s-Return"  'terminal-spawn
  "s-q"       'window-kill
  "s-;"       'launcher-run
  "s-r"       'config-reload!
  "s-Escape"  'gliver-quit
  "s-f"       'window-fullscreen-toggle
  "s-M-space" 'keyboard-layout-next

  ;; move focus to direction
  "s-h"       'container-focus-left
  "s-j"       'container-focus-down
  "s-k"       'container-focus-up
  "s-l"       'container-focus-right
  "s-n"       'window-focus-next
  "s-p"       'window-focus-prev
  "s-Tab"     'window-focus-next
  "s-S-Tab"   'window-focus-prev
  "s-S-l"     'window-swap-next
  "s-S-h"     'window-swap-prev
  "s-C-Tab"   'window-swap-next
  "s-C-S-Tab" 'window-swap-prev

  ;; move the focused window to direction
  "s-M-h"     'window-container-move-left
  "s-M-j"     'window-container-move-down
  "s-M-k"     'window-container-move-up
  "s-M-l"     'window-container-move-right

  ;; move workspace focus to direction
  "s-C-h"     'workspace-focus-left
  "s-C-j"     'workspace-focus-down
  "s-C-k"     'workspace-focus-up
  "s-C-l"     'workspace-focus-right

  ;; move to workspace
  "s-1"       '(workspace-focus-by-name "1")
  "s-2"       '(workspace-focus-by-name "2")
  "s-3"       '(workspace-focus-by-name "3")
  "s-4"       '(workspace-focus-by-name "4")
  "s-5"       '(workspace-focus-by-name "5")
  "s-6"       '(workspace-focus-by-name "6")
  "s-7"       '(workspace-focus-by-name "7")

  ;; split containers (only for manual layouts)
  "s-s"         'container-split-horizontal
  "s-v"         'container-split-vertical
  "s-S-q"       'container-destroy
  "s-D"         'container-destroy-others

  ;; special keys for volume, brightness, and screenshot
  "XF86AudioMute"         'media-audio-mute
  "XF86AudioLowerVolume"  'media-audio-volume-decrease
  "XF86AudioRaiseVolume"  'media-audio-volume-increase
  "XF86AudioMicMute"      'media-mic-mute
  "XF86MonBrightnessDown" 'media-brightness-decrease
  "XF86MonBrightnessUp"   'media-brightness-increase
  "Print"                 'media-screenshot

  ; "s-w"     '(enter-keymap *workspace-map*)
  "s-S-z"   '(enter-keymap *hotkeygrab-map*)
  "s-space" '(enter-keymap *root-map*))

(define-keys *workspace-map*
  ;; move window to workspace in direction
  "s-S-h" 'window-workspace-move-left
  "s-S-j" 'window-workspace-move-down
  "s-S-k" 'window-workspace-move-up
  "s-S-l" 'window-workspace-move-right)

(define-keys *help-map*
  "v" 'describe-variable
  "f" 'describe-command
  "k" 'describe-key
  "?" 'describe-top-map)

(define-keys *hotkeygrab-map*
  "s-S-z"     '(enter-keymap *top-map*))

; (define-keys *container-map*
;   "h" 'container-grow-towards-left-margin
;   "j" 'container-grow-towards-bottom-margin
;   "k" 'container-grow-towards-top-margin
;   "l" 'container-grow-towards-right-margin

;   "S-l" 'container-shrink-towards-left-margin
;   "S-k" 'container-shrink-towards-bottom-margin
;   "S-j" 'container-shrink-towards-top-margin
;   "S-h" 'container-shrink-towards-right-margin)

(define-keys *root-map*
  "h" '(enter-keymap *help-map*)
  "w" '(enter-keymap *window-map*)
  ; "c" '(enter-keymap *container-map*)
  "W" '(enter-keymap *workspace-map*))

(keybinding-sync!)

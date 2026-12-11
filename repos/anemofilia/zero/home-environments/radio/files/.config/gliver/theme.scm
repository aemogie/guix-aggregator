;(define-module (gliver theme)
;  #|Cairo|#
;  #| |# #:use-module (cairo)
;
;  #|ice-9|#
;  #|F|# #:use-module (ice-9 format)
;  #|M|# #:use-module (ice-9 match)
;  #|R|# #:use-module (ice-9 rdelim)
;
;  #|gliver core|#
;  #|C|# #:use-module (gliver core config)
;        #:use-module (gliver core container)
;
;  #|gliver contrib ui gleui|#
;  #| |# #:use-module (gliver contrib ui gleui)
;  #|P|# #:use-module (gliver contrib ui gleui palette)
;
;  #|gliver contrib ui container|#
;  #|C|# #:use-module (gliver contrib ui container container-border)
;        #:use-module (gliver contrib ui container container-tab-indicator)
;
;  #|gliver contrib ui overlay|#
;  #|O|# #:use-module (gliver contrib ui overlay which-key)
;
;  #|gliver contrib ui wallpaper|#
;  #|W|# #:use-module (gliver contrib ui wallpaper wallpaper-basic)
;
;  #|gliver deps|#
;  #|C|# #:use-module (gliver deps color)
;
;  #|radix system|#
;  #|M|# #:use-module (radix system monitoring))

(use-modules
  (ice-9 format)
  (ice-9 match)
  (ice-9 rdelim)
  (gliver core config)
  (gliver core container)
  (gliver contrib ui gleui)
  (gliver contrib ui gleui palette)
  (gliver contrib ui container container-border)
  (gliver contrib ui container container-tab-indicator)
  (gliver contrib ui overlay which-key)
  (gliver contrib ui wallpaper wallpaper-basic)
  (gliver deps color))

;; Theme ___________________________________________________________________________
(set! *theme-border-radius* 0)
(set! *theme-border-width* 1)
(set! *theme-font* "Meslo LG M DZ")
(set! *theme-font-size* 9)

;; Colors
(define *theme-white* "#CAD3F5")
(define *theme-gray* "#333333")
(define *theme-dark-gray* "#888888")
(define *theme-black* "#1A1A1A")
(define *theme-red* "#DF6760")
(define *theme-green* "#8BE760")
(define *theme-yellow* "#FFD17A")
(define *theme-blue* "#9688D9")
(define *theme-magenta* "#FC97FF")
(define *theme-cyan* "#86ADFF")

(define *theme-fg-alt* *theme-blue*)

;; Window __________________________________________________________________________
(set! *window-border-width* *theme-border-width*)

;; Container _______________________________________________________________________
(set! *container-border-radius* *theme-border-radius*)
(set! *container-border-width* *theme-border-width*)
(set! *container-inner-gap* 5)
(set! *container-outer-gap* 10)
(set! *container-border-color-focused* *theme-blue*)
(container-border-enable!)

(set! *container-tab-indicator-height* 16)
(set! *container-tab-indicator-active-text-color* *theme-blue*)
(set! *container-tab-indicator-active-bg-color* *theme-gray*)
(set! *container-tab-indicator-inactive-bg-color* *theme-black*)
(set! *container-tab-indicator-unfocused-active-bg-color* *theme-black*)
(set! *container-tab-indicator-unfocused-active-text-color* *theme-white*)
(set! *container-tab-indicator-font* *theme-font*)
(set! *container-tab-indicator-font-size* *theme-font-size*)
(set! *container-tab-indicator-gap* 2)
(container-tab-indicator-enable!)

;; Palette _________________________________________________________________________
(set! *palette-border-radius* *theme-border-radius*)
(set! *palette-border-width* *theme-border-width*)
(set! *palette-border-color* *theme-blue*)
(set! *palette-bg-color* *theme-black*)
(set! *palette-selected-bg-color* *theme-gray*)
(set! *palette-input-bg-color* *theme-gray*)
(set! *palette-font* *theme-font*)
(set! *palette-font-size* *theme-font-size*)
(set! *palette-cursor-width* *theme-border-width*)
(set! *palette-candidates-count* 5)

(set! *palette-doc-color* *palette-name-color*)
(set! *palette-match-color* *theme-blue*)
(set! *palette-value-color* *theme-blue*)

;; Gleui-toast _____________________________________________________________________
(set! *gleui-toast-row-gap* 0)
(set! *gleui-toast-column-gap* 10)
(set! *gleui-toast-border-radius* *theme-border-radius*)
(set! *gleui-toast-border-width* *theme-border-width*)
(set! *gleui-toast-icon-border-radius* *theme-border-radius*)
(set! *gleui-toast-font* *theme-font*)
(set! *gleui-toast-font-size* *theme-font-size*)
(gleui-install-all!)

;; Which-key _______________________________________________________________________
(set! *which-key-bg-color* *palette-bg-color*)
(set! *which-key-fg-color* *palette-fg-color*)
(set! *which-key-keymap-color* *palette-fg-color*)
(set! *which-key-font* *theme-font*)
(set! *which-key-font-size* *theme-font-size*)
(set! *which-key-border-radius* *theme-border-radius*)
(set! *which-key-border-width* *theme-border-width*)
(which-key-enable!)

;; Statusbar _______________________________________________________________________
(load "theme/statusbar.scm")

;; Notification daemon _____________________________________________________________
(set! *notification-daemon-bg-color* *theme-black*)
(set! *notification-daemon-font* *theme-font*)
(set! *notification-daemon-width* 300)
(set! *notification-daemon-icon-size* 32)
(set! *notification-daemon-margin* (+ *statusbar-height* 10))
(set! *notification-daemon-border-radius* *theme-border-radius*)
(set! *notification-daemon-border-width* *theme-border-width*)
(set! *notification-daemon-icon-border-radius* *theme-border-radius*)

;; Wallpaper _______________________________________________________________________
(set! *wallpaper* "~/media/pictures/wallpapers/wall-compressed.png")
(wallpaper-enable!)

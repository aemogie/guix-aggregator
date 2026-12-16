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

(load "statusbar/modules/icon.scm")
(load "statusbar/modules/separator.scm")
(load "statusbar/modules/ram.scm")
(load "statusbar/modules/workspaces.scm")

;; Statusbar _______________________________________________________________________
(set! *statusbar-margin-top* 0)
(set! *statusbar-margin-bottom* 0)
(set! *statusbar-margin-left* 0)
(set! *statusbar-margin-right* 0)
(set! *statusbar-height* 16)
(set! *statusbar-padding-x* 0)
(set! *statusbar-border-radius* *theme-border-radius*)
(set! *statusbar-border-width* 0)
(set! *statusbar-pill-radius* *theme-border-radius*)
(set! *statusbar-pill-padding-x* 0)
(set! *statusbar-spacing* 0)
(set! *statusbar-bg-color* *theme-black*)
(set! *statusbar-fg-color* *theme-white*)
(set! *statusbar-font* *theme-font*)
(set! *statusbar-font-size* *theme-font-size*)

(define (status->colors status)
  (let ((bg (if (member 'active status) *theme-gray* *theme-black*))
        (fg (cond ((member 'urgent status) *theme-yellow*)
                  ((member 'active status) *theme-blue*)
                  (else                    *theme-white*)))
        (top (cond ((member 'urgent status) *theme-yellow*)
                   ((and (member 'active status)
                         (member 'occupied status)) *theme-blue*)
                   ((member 'active status) *theme-gray*)
                   ((member 'occupied status) *theme-white*)
                   (else                      *theme-black*))))
    (values bg fg top)))

(define theme-statusbar
  (make-statusbar
   #:modules-left
   `(,(make-module-workspaces
        #:status->colors status->colors
        #:custom-labels
        '(("1" . "α") ("2" . "β") ("3" . "γ") ("4" . "δ")
          ("5" . "ε") ("6" . "ζ") ("7" . "η") ("8" . "•"))
        #:padding-x 3
        #:padding-y 0))
   #:modules-center '()
   #:modules-right
   `(,(make-separator #:color-1 *theme-gray* #:color-2 *theme-black*)
     ,(make-module-net-speed
        #:padding-x 3
        #:padding-y 0
        #:fg-color *theme-fg-main*
        #:format-template " ~a  ~a"
        #:border-radius *theme-border-radius*
        #:bg-color *theme-gray*)
     ,(make-separator #:color-1 *theme-black* #:color-2 *theme-gray*)
     ,(make-module-ram
        #:padding-x 5
        #:padding-y 0
        #:bg-color *statusbar-bg-color*
        #:fg-color *theme-fg-main*
        #:border-radius *theme-border-radius*)
     ,(make-separator #:color-1 *theme-gray* #:color-2 *theme-black*)
     ,(make-module-cpu
        #:padding-x 5
        #:padding-y 0
        #:border-radius *theme-border-radius*
        #:bg-color *theme-gray*)
     ,(make-separator #:color-1 *theme-black* #:color-2 *theme-gray*)
     ,(make-module-cpu-temp
        #:padding-x 5
        #:padding-y 0
        #:border-radius *theme-border-radius*
        #:fg-color *theme-fg-main*
        #:fg-warning *theme-fg-main*
        #:fg-critical *theme-fg-main*)
     ,(make-separator #:color-1 *theme-gray* #:color-2 *theme-black*)
     ,(make-module-volume
        #:padding-x 5
        #:padding-y 0
        #:fg-color *theme-fg-main*
        #:border-radius *theme-border-radius*
        #:bg-color *theme-gray*)
     ,(make-separator #:color-1 *theme-black* #:color-2 *theme-gray*)
     ,(make-module-battery
        #:padding-x 5
        #:padding-y 0
        #:border-radius *theme-border-radius*
        #:fg-color *theme-fg-main*
        #:fg-warning *theme-fg-main*
        #:fg-critical *theme-fg-main*
        #:fg-charging *theme-fg-main*)
    ,(make-separator #:color-1 *theme-gray* #:color-2 *theme-black*)
    ,(make-module-date
       #:formats `("%a %d %b %H:%M")
       #:padding-x 5
       #:padding-y 0
       #:border-radius *theme-border-radius*
      #:bg-color *theme-gray*))))
(statusbar-assign-all! theme-statusbar)
(statusbar-enable!)

(use-modules (cairo) (gliver contrib ui gleui) (gliver deps color))

(define (statusbar-cairo-left-triangle cr x y w h)
  "Draw a triangle pointing to the left at (X, Y) with width W, and height H."
  (cairo-move-to cr x (+ y (/ h 2)))
  (cairo-line-to cr (+ x w) y)
  (cairo-line-to cr (+ x w) (+ y h))
  (cairo-close-path cr))

(define (statusbar-cairo-left-anti-triangle cr x y w h)
  "Draw a triangle pointing to the left at (X, Y) with width W, and height H."
  (cairo-move-to cr x (+ y (/ h 2)))
  (cairo-line-to cr (+ x w) y)
  (cairo-line-to cr x y)
  (cairo-line-to cr x (+ y h))
  (cairo-line-to cr (+ x w) (+ y h))
  (cairo-line-to cr x (+ y (/ h 2)))
  (cairo-close-path cr))

(define* (make-separator #:key (width (floor/ *statusbar-height* 2)) color-1 color-2)

  (define* (separator-widget module output #:key (bar-height *statusbar-height*)
                                           #:allow-other-keys)
    (gleui-w-custom
     (lambda (cr avail-h avail-w)
       (values width *statusbar-height*))

     (lambda (cr x y width height push-hit!)
       (define (%set-color! hex)
         (let ((rgba (and hex (parse-hex-color-rgba hex))))
           (when rgba (apply cairo-set-source-rgba cr rgba))
           #t))

       (cairo-save cr)
       (when (%set-color! color-1)
         (statusbar-cairo-left-triangle cr x y width *statusbar-height*)
         (cairo-fill cr))
       (when (%set-color! color-2)
         (statusbar-cairo-left-anti-triangle cr x y width *statusbar-height*)
         (cairo-fill cr))
       (cairo-restore cr)
       #f)))

  (make-statusbar-module
    #:id 'separator
    #:name "Separator"
    #:interval #f
    #:bg-color #f
    #:padding-x 0
    #:padding-y 0
    #:widget-fn separator-widget))

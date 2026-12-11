(use-modules (gliver contrib ui gleui)
             (radix system monitoring))

(define* (make-module-ram #:key
                          (id 'ram)
                          (section 'right)
                          (interval 2)
                          (border-radius 0)
                          bg-color
                          fg-color
                          (padding-x 10)
                          (padding-y 4))
  "Create a RAM / Memory usage module."

  (define (%update module output)
    (let* ((used-kB (current-ram-usage))
           (used-MB (inexact->exact (round/ used-kB 1024)))
           (state (statusbar-module-state module))
           (text (format #f " ~dMB" used-MB)))
      (statusbar-module-text-set! module text)
      (statusbar-module-fg-color-set! module fg-color)
      (statusbar-module-tooltip-set! module text)
      (statusbar-module-state-set! module `((used-kB . ,used-kB)))))

  (make-statusbar-module
   #:id id
   #:name "RAM"
   #:section section
   #:interval interval
   #:bg-color bg-color
   #:fg-color fg-color
   #:border-radius border-radius
   #:padding-x padding-x
   #:padding-y padding-y
   #:update-fn %update))

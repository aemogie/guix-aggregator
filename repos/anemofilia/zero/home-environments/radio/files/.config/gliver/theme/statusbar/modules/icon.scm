(use-modules (gliver contrib ui gleui))

(define* (make-icon-module
                   #:key (id (gensym "mod-"))
                         (name "Module")
                         (path name)
                         (section 'right)
                         (interval #f)
                         (height height)
                         (state '())
                         (bg-color #f)
                         (fg-color #f)
                         (padding-x #f)
                         (padding-y #f)
                         (update-fn #f)
                         (widget-fn #f)
                         (hooks '()))
  (make-statusbar-module
    #:id id
    #:name name
    #:section section
    #:interval interval
    #:state state
    #:bg-color bg-color
    #:fg-color fg-color
    #:padding-x padding-x
    #:padding-y padding-y
    #:update-fn update-fn
    #:widget-fn widget-fn
    #:hooks hooks
    #:widget-fn (lambda* (module output #:key #:allow-other-keys)
                  (gleui-w-icon (gleui-load-icon path) #:size height))))

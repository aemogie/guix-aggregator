(define-module (gliver input)
  #:use-module (gliver core keyboard)
  #:declarative? #f)

(set! *keyboard-layouts* '("br"))

(set! *keyboard-variants* '("thinkpad"))

(set! *keyboard-options*
      '("grp:menu_switch"
        ; "parens:swap_brackets"
        "caps:swapescape"))

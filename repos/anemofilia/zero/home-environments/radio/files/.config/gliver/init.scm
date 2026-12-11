(add-to-load-path "..")

(use-modules
 (gliver core)
 (gliver core keyboard))

(log-level-set! 'debug)
(log-info "Loading init.scm configuration")

(load "rules.scm")
(load "keybinds.scm")
(load "input.scm")
(load "theme.scm")

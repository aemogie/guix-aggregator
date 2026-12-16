(add-to-load-path "..")

(use-modules
 (gliver core)
 (gliver core keyboard))

(log-level-set! 'debug)
(log-info "Loading commands.scm")
(load "commands.scm")
(log-info "Loading rules.scm")
(load "rules.scm")
(log-info "Loading keybinds.scm")
(load "keybinds.scm")
(log-info "Loading input.scm")
(load "input.scm")
(log-info "Loading theme.scm")
(load "theme.scm")

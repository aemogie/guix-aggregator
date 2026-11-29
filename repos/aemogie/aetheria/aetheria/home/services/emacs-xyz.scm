(define-module (aetheria home services emacs-xyz)
  #:use-module ((ice-9 match) #:select (match-lambda))
  #:use-module ((guix gexp) #:select (gexp
                                      gexp?))
  #:use-module ((srfi srfi-1) #:select (concatenate))
  #:use-module ((gnu services) #:select (service-type
                                          service-extension))
  #:use-module ((gnu packages emacs-xyz) #:select (emacs-vertico
                                                   emacs-marginalia
                                                   emacs-orderless))
  #:use-module ((aetheria home services emacs) #:select (home-emacs-service-type
                                                         home-emacs-configuration))
  #:export (aetheria-home-emacs-ui-service-type))

(define home-emacs-init-service-type
  (service-type
    (name 'home-emacs-elisp)
    (description "shorthand wrapper service to extend only via elisp")
    (extensions (list (service-extension home-emacs-service-type
                                         (lambda (ext) (list (home-emacs-configuration (extra-code ext)))))))
    (compose concatenate)
    (extend append)
    (default-value '())))

(define home-emacs-packages-service-type
  (service-type
    (name 'home-emacs-elisp)
    (description "shorthand wrapper service to extend only via packages")
    (extensions (list (service-extension home-emacs-service-type
                                         (lambda (ext) (list (home-emacs-configuration (extra-packages ext)))))))
    (compose concatenate)
    (extend append)
    (default-value '())))

(define home-emacs-customize-service-type
  (service-type
    (name 'home-emacs-customize)
    (description "set options via the emacs defcustom interface")
    (extensions (list (service-extension home-emacs-init-service-type
                                         (lambda (ext) (map (match-lambda
                                                              ;; (((? symbol? key) . (? gexp? value)) #~(setopt #$key #$value))
                                                              (((? symbol? key) . value) #~(setopt #$key '#$value)))
                                                            ext)))))
    (compose concatenate)
    (extend append)
    (default-value '())))

(define home-emacs-default-frame-alist-service-type
  (service-type
    (name 'aetheria-home-emacs-vertico)
    (description "aetheria emacs vertico configuration")
    (extensions (list (service-extension home-emacs-customize-service-type
                                         (lambda (alist)
                                           `((default-frame-alist .
                                               ,(map (match-lambda
                                                       ;; (((? symbol? key) . (? gexp? value)) (cons '#$key #$value))
                                                       (((? symbol? key) . value) (cons key value)))
                                                     alist)))))))
    (compose concatenate)
    (extend append)
    (default-value '())))


(define aetheria-home-emacs-vertico-service-type
  (service-type
    (name 'aetheria-home-emacs-vertico)
    (description "aetheria emacs vertico configuration")
    (extensions (list (service-extension home-emacs-packages-service-type
                                         (const (list emacs-vertico)))
                      (service-extension home-emacs-customize-service-type
                                         (const '((vertico-mode . #t)
                                                  ;; should be extended by reka
                                                  (vertico-flat-mode . #t))))))
    (default-value #f)))

(define aetheria-home-emacs-marginalia-service-type
  (service-type
    (name 'aetheria-home-emacs-marginalia)
    (description "aetheria emacs marginalia configuration")
    (extensions (list (service-extension home-emacs-packages-service-type
                                         (const (list emacs-marginalia)))
                      (service-extension home-emacs-customize-service-type
                                         (const '((marginalia-mode . #t))))))
    (default-value #f)))

(define aetheria-home-emacs-orderless-service-type
  (service-type
    (name 'aetheria-home-emacs-orderless)
    (description "aetheria emacs orderless configuration")
    (extensions (list (service-extension home-emacs-packages-service-type
                                         (const (list emacs-orderless)))
                      (service-extension home-emacs-customize-service-type
                                         (const '((completion-category-overrides . ((file . ((styles . (basic partial-completion))))))
                                                  (completion-styles . (orderless basic)))))))
    (default-value #f)))

(define aetheria-home-emacs-modus-service-type
  (service-type
    (name 'aetheria-home-emacs-modus)
    (description "aetheria emacs modus configuration")
    (extensions (list (service-extension home-emacs-customize-service-type
                                         (const '((modus-themes-common-palette-overrides
                                                   . ((bg-mode-line-inactive bg-main)
	                                              (bg-mode-line-active   bg-main)
	                                              (bg-dim                bg-main)))
                                                  (custom-enabled-themes . (modus-vivendi)))))))
    (default-value #f)))

(define aetheria-home-emacs-font-service-type
  (service-type
    (name 'aetheria-home-emacs-font)
    (description "aetheria emacs font configuration")
    (extensions (list (service-extension home-emacs-default-frame-alist-service-type
                                         (const '((font . "Aporetic Sans Mono 13"))))
                      (service-extension home-emacs-customize-service-type
                                         (const '((line-spacing . 0.5))))))
    (default-value #f)))

(define aetheria-home-emacs-declutter-service-type
  (service-type
    (name 'aetheria-home-emacs-modus)
    (description "aetheria emacs declutter configuration")
    (extensions (list (service-extension home-emacs-default-frame-alist-service-type
                                         (const '((undecorated . #t)
                                                  (vertical-scroll-bars . #f))))
                      (service-extension home-emacs-customize-service-type
                                         (const '((max-mini-window-height . 1)
                                                  (menu-bar-mode . #f)
                                                  (scroll-bar-mode . #f)
                                                  (tool-bar-mode . #f)
                                                  (tooltip-mode . #f))))
                      (service-extension home-emacs-init-service-type
                                         (const (list #~(set-default-toplevel-value 'inhibit-startup-screen #t))))))
    (default-value #f)))

(define aetheria-home-emacs-ui-service-type
  (service-type
    (name 'aetheria-home-emacs-vertico)
    (description "aetheria emcas vertico configuration")
    (extensions (list (service-extension aetheria-home-emacs-vertico-service-type (const #f))
                      (service-extension aetheria-home-emacs-marginalia-service-type (const #f))
                      (service-extension aetheria-home-emacs-orderless-service-type (const #f))
                      (service-extension aetheria-home-emacs-modus-service-type (const #f))
                      (service-extension aetheria-home-emacs-font-service-type (const #f))
                      (service-extension aetheria-home-emacs-declutter-service-type (const #f))))
    (default-value #f)))

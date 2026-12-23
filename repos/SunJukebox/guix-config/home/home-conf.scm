(define-module (anon home home-conf)
  #:use-module (guix gexp)
  #:use-module (guix channels)

  #:use-module (gnu packages shells)
  #:use-module (gnu packages gnupg)
  #:use-module (gnu packages emacs)

  #:use-module (gnu)
  #:use-module (gnu home)
  #:use-module (gnu home services)
  #:use-module (gnu home services desktop)
  ;; #:use-module (gnu home services dotfiles)
  #:use-module (gnu home services gnupg)
  #:use-module (gnu home services guix)
  #:use-module (gnu home services shells)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu home services sound)

  #:use-module (anon packages my-packages)

  #:use-module (anon home services desktop)
  #:use-module (anon home services emacs)
  #:use-module (anon home services my-services))

(define my-home
  (home-environment
   (packages %home-packages)
   (services %home-services)))
    
my-home

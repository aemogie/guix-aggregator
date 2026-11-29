(define-module (lib emacs)
  #:use-module (gnu packages emacs)
  #:use-module (nongnu packages emacs)
  #:use-module (gnu packages emacs-xyz)
  #:use-module (gnu packages guile-xyz)
  #:use-module (wlo packages emacs-xyz)
  #:export (wlo-emacs-packages))

(define wlo-emacs-packages
  (list
   emacs-pgtk                 ; the big emacs package
   
   emacs-no-littering
   emacs-pdf-tools
   emacs-meow
   emacs-beacon
   emacs-avy
   emacs-eat
   emacs-rainbow-delimiters
   emacs-prism ; currently not really using this but i want to in the future
   emacs-smartparens
   emacs-app-launcher
   emacs-vertico
   emacs-marginalia
   emacs-company
   emacs-embark
   emacs-orderless
   emacs-mood-line
   emacs-org-roam
   ;; emacs-org-roam-ui                   ; requires nonguix
   emacs-magit
   emacs-autothemer
   emacs-ef-themes
   ;; emacs-elcord                        ; from my repo, useless garbage
   emacs-pass
   emacs-password-store
   emacs-password-store-otp
   emacs-guix
   emacs-debbugs                       ; tracking for guix bugs
   emacs-envrc                         ; direnv integration
   emacs-geiser
   emacs-geiser-guile
   emacs-geiser-hoot
   emacs-flycheck-guile
   emacs-yasnippet
   emacs-yasnippet-snippets
   emacs-nerd-icons
   emacs-expand-region
   emacs-sly
   emacs-sly-asdf
   emacs-sly-macrostep

   emacs-php-mode
   emacs-composer
   emacs-elvish-mode                   ; from my repo
   
   emacs-elfeed
   emacs-elfeed-org
   emacs-elfeed-tube                   ; from my repo
   emacs-elfeed-tube-mpv               ; ditto
   emacs-gptel

   emacs-rainbow-mode
   emacs-vundo
   emacs-yaml-mode
   emacs-gcmh
   emacs-ligature
   emacs-olivetti
   emacs-org-modern
   emacs-nftables-mode
   emacs-markdown-mode
   emacs-0x0                           ; pastebin (shoutouts mia)
   emacs-dirvish
   emacs-circe
   emacs-ultra-scroll
   ;; Email
   emacs-mu4e-alert
   emacs-message-view-patch
   emacs-pinentry

   emacs-lsp-mode
   emacs-lsp-ui
   emacs-dap-mode

   emacs-posframe
   emacs-transient-posframe
   emacs-vertico-posframe
   emacs-company-posframe
   ))

(define-module (anon home services dotemacs)
  #:use-module (guix build-system copy)
  #:use-module (guix gexp)
  #:use-module (guix git)
  #:use-module (guix git-download)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix packages)
  #:use-module (guix profiles)
  #:use-module (guix utils)
  #:use-module (srfi srfi-13)

  #:use-module (gnu)
  #:use-module (gnu packages)
  #:use-module (gnu services)

  #:use-module (gnu home services)

  #:use-module (anon home services emacs)

  #:export (emacs-my-dotemacs my-emacs-service-type))

(use-package-modules emacs
                     emacs-xyz
                     shells
                     imagemagick
                     python-xyz
                     tree-sitter)

(define %my-emacs
  (if (getenv "WAYLAND_DISPLAY")
      emacs-pgtk
      emacs))

(define %my-tree-sitter-langs
  (list tree-sitter-elisp tree-sitter-latex tree-sitter-lua tree-sitter-python
        tree-sitter-scheme))

(define %my-lang-servers
  (list python-lsp-server))

(define %my-emacs-packages
  (append (list
           ;; Configuration.
           ;; emacs-no-littering

	       ;; Base
           emacs-avy
           emacs-embark
           emacs-vertico
           emacs-marginalia
           emacs-cape
           emacs-corfu
           emacs-consult
           emacs-kind-icon
           emacs-eat
           emacs-orderless
           emacs-meow

           ;; Dev
           ;; Git.
           emacs-magit
           emacs-magit-todos
           emacs-forge
           emacs-git-modes

           ;; Markdown
           emacs-markdown-mode

           ;; TeX
           emacs-auctex
           emacs-cdlatex
           emacs-aas
	       
           ;; Lisps and Schemes
           emacs-flycheck
           emacs-flycheck-guile
           emacs-geiser
           emacs-geiser-guile
           emacs-guix
           emacs-macrostep
           emacs-macrostep-geiser
           ;; emacs-parinfer-rust-mode
           emacs-paredit

           ;; Snippets.
           emacs-yasnippet

           ;; Org-mode
           emacs-org-roam

	       ;; Note-taking
	       emacs-denote
	       emacs-denote-journal
	       emacs-denote-markdown
	       emacs-denote-sequence
	       emacs-denote-silo

           ;; Doc-toc
           emacs-pdf-tools
           emacs-djvu
           emacs-doc-toc

	       ;; Dependencies
	       imagemagick) %my-tree-sitter-langs %my-lang-servers))

(define (my-emacs-configuration _)
  (home-emacs-configuration
   (emacs %my-emacs)
   (packages %my-emacs-packages)))

(define (my-emacs-environment-service _)
  `(("EDITOR" . "emacsclient")
    ("VISUAL" . "$EDITOR")
    ("ESHELL" . ,(file-append zsh "/bin/zsh"))))

(define emacs-my-dotemacs
  (let ((commit "9b206623aa58acc257ec17a99277479a57a65df2")
        (revision "1"))
    (package
     (name "emacs-my-dotemacs")
     (version (git-version "head" revision commit))
     (source (origin
              (method git-fetch)
              (uri (git-reference
                    (url "https://github.com/SunJukebox/dotemacs.git")
                    (commit commit)))
              (sha256
               (base32
		        "1qb95haib5ahbwvjxw5z3r26iz3f4d6p8fyna6lls0ghl0m34inw"))
              (file-name (git-file-name name version))))
     (build-system copy-build-system)
     (arguments
      `(#:install-plan
        '(("early-init.el" "early-init.el")
          ("init.el" "init.el")
          ("lisp/" "lisp/")
          ("plugins/" "plugins/"))))
     (home-page "https://github.com/SunJukebox/dotemacs")
     (synopsis "My Emacs config")
     (description "This contains my config for Emacs")
     (license license:gpl3+))))

(define (my-dotemacs _)
  `(("emacs/early-init.el" ,(file-append emacs-my-dotemacs "/early-init.el"))
    ("emacs/init.el" ,(file-append emacs-my-dotemacs "/init.el"))
    ("emacs/lisp" ,(file-append emacs-my-dotemacs "/lisp"))
    ("emacs/plugins" ,(file-append emacs-my-dotemacs "/plugins"))))

(define my-emacs-service-type
  (service-type
   (inherit home-emacs-service-type)
   (name 'my-emacs-service)
   (extensions
    (append (service-type-extensions home-emacs-service-type) 
            (list (service-extension home-environment-variables-service-type
                                     my-emacs-environment-service)
                  (service-extension home-xdg-configuration-files-service-type
                                     my-dotemacs))))
   (default-value (home-emacs-configuration
                   (emacs %my-emacs)
                   (packages %my-emacs-packages)))
   (description "Install Emacs into home profile and run its daemon.")))

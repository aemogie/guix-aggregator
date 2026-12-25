;;; SPDX-License-Identifier: GPL-3.0-or-later
;;; Copyright © 2026 Hilton Chain <hako@ultrarare.space>

(use-modules (ice-9 match)
             (srfi srfi-1)
             (srfi srfi-19)
             (srfi srfi-26)
             (srfi srfi-71)
             (blue build)
             (blue states)
             (blue subprocess)
             (blue types)
             (blue types blueprint)
             (blue types buildable)
             (blue types command)
             (blue types configuration)
             (blue types variable)
             (guix records)
             (guix utils))


;;;
;;; Helpers.
;;;

(define-syntax %substitute-urls
  (identifier-syntax
   (string-append "--substitute-urls=" #%?URL)))

(define-syntax %build-options
  (identifier-syntax
   `("--keep-failed"
     "--keep-going"
     "--verbosity=1"
     ,%substitute-urls)))

(define ($ cmd)
  (match cmd
    ((prog . args)
     (let ((exit-val (popen prog args)))
       (zero? exit-val)))))

(define* ($guix args #:key use-guix-fork? (channels "channels.lock")
                #:allow-other-keys)
  (if (getenv "GUIX")                   ;Using pre-inst-env.
      ($ `("guix" ,@args))
      ($ `("guix" "time-machine" ,%substitute-urls
           "-C" ,@(if use-guix-fork?
                      '("channels-fork.lock" "--disable-authentication" "--unsafe-channel-evaluation")
                      (list channels))
           "--" ,@args))))

(define ($emacs args)
  ($guix `("shell" "--pure" "emacs-minimal" "git-minimal" "--" "emacs" ,@args)))


(define (build-header action target)
  (format #f "~a\t~a" action target))
(define (print-header action target)
  (format (current-output-port) "\t~a~%" (build-header action target)))

(define (config-path name)
  (format #f "tangled/~a/~a.scm" (basename name) (basename name)))
(define (config-deploy name)
  (format #f "deploy/~a.scm" (basename name)))

(define (image-source name)
  (format #f "config/live/~a.scm" name))
(define (image-name variant)
  (format #f "rosenthal-~a-~a.~a.iso"
          variant
          (date->string (current-date) "~Y~m~d")
          (%current-system)))


;;;
;;; Classes.
;;;

(define-blue-class <literate-buildable>
  (inherit <buildable>)
  (constructor literate-buildable)
  (predicate literate-buildable?)
  (fields
   (name
    (getter literate-buildable-name))))

(define-blue-method (ask-build-manifest (this <literate-buildable>)
                                        (_inputs <list>)
                                        (outputs <list>))
  (define-values (inputs source)
    (let ((inputs source (partition literate-buildable? (ask-inputs this))))
      (values inputs (first source))))

  (define (library-of-babel lst)
    (append-map
     (lambda (x)
       (cond
        ((string? x)
         (list x))
        ((literate-buildable? x)
         (library-of-babel (ask-inputs x)))
        (else '())))
     lst))

  (define (output->block-name output)
    "$PWD/tangled/dorphine/dorphine.scm -> dorphine.scm"
    (let* ((tangled-dir (in-vicinity (getcwd) "tangled"))
           (stripped (substring output (1+ (string-length tangled-dir))))
           (block-name (substring stripped (1+ (string-index stripped #\/)))))
      block-name))

  (make-build-manifest
   (build-header "TANGLE" (literate-buildable-name this))
   (lambda ()
     ($emacs
      `("--quick" "--batch"
        "--load" "ob-tangle"
        "--load" "ob-lob"
        "--load" "project"
        "--eval" "(add-to-list 'org-babel-default-header-args '(:noweb-prefix . \"no\"))"
        "--eval" "(setopt org-babel-load-languages '((emacs-lisp . t)))"
        "--eval" "(setopt org-confirm-babel-evaluate nil)"
        "--eval" "(setopt org-id-track-globally nil)"
        ;; XXX: `org-babel-lob-ingest' no longer performs noweb expansion when
        ;; ingesting blocks, redefining it to revert the behavior for now.
        ;; https://github.com/emacs-mirror/emacs/blob/a360712c9d272d950d8d8255ef74570f7e90b7d9/etc/ORG-NEWS#L693-L704
        ;; https://list.orgmode.org/CAFqX0E51ib7+1PHDeQ438nCdyqszaeTtcLSa3G-N9y6yHK-Lhw@mail.gmail.com/
        "--eval"
        ,(call-with-output-string
           (lambda (port)
             (write
              '(defun org-babel-lob-ingest (&optional file)
                 "Add all named source blocks defined in FILE to `org-babel-library-of-babel'."
                 (interactive "fFile: ")
                 (let ((lob-ingest-count 0))
                   (org-babel-map-src-blocks file
                     (let* ((info (org-babel-get-src-block-info 'no-eval))
                            (source-name (nth 4 info)))
                       (when source-name
                         (setf (nth 1 info)
                               (if (org-babel-noweb-p (nth 2 info) :eval)
                                   (org-babel-expand-noweb-references info)
                                 (nth 1 info)))
                         (let ((source (intern source-name)))
                           (setq org-babel-library-of-babel
                                 (cons (cons source info)
                                       (assq-delete-all source org-babel-library-of-babel))))
                         (cl-incf lob-ingest-count))))
                   (message "%d source block%s added to Library of Babel"
                            lob-ingest-count (if (> lob-ingest-count 1) "s" ""))
                   lob-ingest-count))
              port)))
        ,@(append-map
           (lambda (dependency)
             (list "--eval" (format #f "(org-babel-lob-ingest ~s)" dependency)))
           (library-of-babel inputs))
        "--eval"
        ,(call-with-output-string
           (lambda (port)
             (write
              `(with-current-buffer (find-file-noselect ,source)
                 ,@(append-map
                    (lambda (output)
                      `((goto-char (org-babel-find-named-block ,(output->block-name output)))
                        (org-babel-tangle '(4) ,output)))
                    outputs))
              port))))))))


;;;
;;; Buildables.
;;;

(define-record-type* <literate-config>
  literate-config
  make-literate-config
  literate-config?
  this-literate-config
  (name           literate-config-name)
  (build?         literate-config-build?
                  (default #t))
  (deploy?        literate-config-deploy?
                  (default #t))
  (use-guix-fork? literate-config-use-guix-fork?
                  (default #f))
  (source         literate-config-source)
  (inputs         literate-config-inputs
                  (default '()))
  (outputs        literate-config-outputs
                  (default '())))

(define literate-config->buildable
  (match-record-lambda <literate-config>
      (name source inputs outputs)
    (literate-buildable
     (name name)
     (inputs (cons source inputs))
     (outputs outputs))))

(define %shared-config-common
  (literate-config->buildable
   (literate-config
    (name "shared/common")
    (source "config/shared/common.org"))))

(define %shared-config-caddy
  (literate-config->buildable
   (literate-config
    (name "shared/caddy")
    (source "config/shared/caddy.org"))))

(define %shared-config-emacs
  (literate-config->buildable
   (literate-config
    (name "shared/emacs")
    (source "config/shared/emacs.org")
    (inputs
     (list %shared-config-common))
    (outputs
     (map (cut in-vicinity "tangled/emacs" <>)
          '("emacs-init.el"))))))

(define %systems
  (list (literate-config
         (name "ignamma")
         (source "config/ignamma.org")
         (inputs
          (list %shared-config-common))
         (outputs
          (map (cut in-vicinity "tangled/ignamma" <>)
               '("ignamma.scm"
                 "ignamma.nftables"))))

        (literate-config
         (name "involemi")
         (source "config/involemi.org")
         (inputs
          (list %shared-config-common
                %shared-config-caddy))
         (outputs
          (map (cut in-vicinity "tangled/involemi" <>)
               '("involemi.scm"
                 "involemi.caddyfile"
                 "involemi.nftables"
                 "mail-crypt.conf"))))

        (literate-config
         (name "worker")
         (build? #f)
         (source "config/worker.org")
         (outputs
          (map (cut in-vicinity "tangled/worker" <>)
               '("worker.scm"))))

        (literate-config
         (name "chapra")
         (use-guix-fork? #t)
         (source "config/chapra.org")
         (inputs
          (list %shared-config-common
                %shared-config-caddy))
         (outputs
          (map (cut in-vicinity "tangled/chapra" <>)
               '("chapra.scm"
                 "chapra.caddyfile"
                 "chapra.nftables"))))

        (literate-config
         (name "dorphine")
         (use-guix-fork? #t)
         (source "config/dorphine.org")
         (inputs
          (list %shared-config-common
                %shared-config-emacs))
         (outputs
          (map (cut in-vicinity "tangled/dorphine" <>)
               '("dorphine.scm"
                 "dorphine.nftables"
                 "nixpkgs.nix"
                 "dotfiles/.config/fcitx5/conf/classicui.conf"
                 "dotfiles/.config/fcitx5/conf/skk.conf"
                 "dotfiles/.config/fcitx5/config"
                 "dotfiles/.config/git/config"
                 "dotfiles/.config/jj/config.toml"
                 "dotfiles/.config/mako/config"
                 "dotfiles/.config/waybar/style.css"
                 "dotfiles/.config/wgetrc"
                 "dotfiles/.config/xdg-desktop-portal/niri-portals.conf"))))

        (literate-config
         (name "nuporta")
         (use-guix-fork? #t)
         (source "config/nuporta.org")
         (inputs
          (list %shared-config-common))
         (outputs
          (map (cut in-vicinity "tangled/nuporta" <>)
               '("nuporta.scm"
                 "nuporta.nftables"
                 "nuporta.caddyfile"))))

        (literate-config
         (name "mirror")
         (build? #f)
         (source "config/mirror.org")
         (inputs
          (list %shared-config-common
                %shared-config-caddy))
         (outputs
          (map (cut in-vicinity "tangled/mirror" <>)
               '("mirror.scm"
                 "mirror.caddyfile"
                 "cache-sg.caddyfile"
                 "cache-us-lax.caddyfile"))))))

(define %images
  '("minimal"
    "niri"))

(define (systems-from-arguments arguments)
  "Select %systems from ARGUMENTS, select all if no argument is provided."
  (if (null? arguments)
      %systems
      (filter (lambda (system)
                (member (literate-config-name system) arguments))
              %systems)))

(define (images-from-arguments arguments)
  "Select %images from ARGUMENTS, select all if no argument is provided."
  (if (null? arguments)
      %images
      (filter (lambda (image)
                (member image arguments))
              %images)))


;;;
;;; Commands.
;;;

(define-command (update-command arguments)
  ((invoke "update")
   (category 'development)
   (synopsis "Update channels.lock to latest channel revisions"))
  ($guix `("repl" "--" "scripts/write-channels.scm")
         #:channels "channels.scm"))

(define (for-each-system header proc systems)
  (every identity
         (map-in-order
          (match-record-lambda <literate-config>
              (name use-guix-fork?)
            (print-header header name)
            ($guix (proc name) #:use-guix-fork? use-guix-fork?))
          systems)))

(define (graph-commands guix-command)
  (lambda (name)
    `("shell" "bash-minimal" "graphviz-minimal" "imv"
      ,@%build-options
      ,@(if (dry-build?) '("--no-grafts" "--dry-run") `())
      "--"
      "bash" "-c"
      ,(string-join
        (list (format #f "guix system ~a ~a" guix-command (config-path name))
              "dot -Tsvg -Granksep=2"
              "imv -")
        " | "))))

(define-command (extension-graph-command arguments)
  ((invoke "extension-graph")
   (category 'development)
   (synopsis "Show Guix System service extension graph")
   (help "[SYSTEMS] ..."))
  (for-each-system "EXTENSION GRAPH"
                   (graph-commands "extension-graph")
                   (filter literate-config-build?
                           (systems-from-arguments arguments))))

(define-command (shepherd-graph-command arguments)
  ((invoke "shepherd-graph")
   (category 'development)
   (synopsis "Show Guix System Shepherd services graph")
   (help "[SYSTEMS] ..."))
  (for-each-system "SHEPHERD GRAPH"
                   (graph-commands "shepherd-graph")
                   (filter literate-config-build?
                           (systems-from-arguments arguments))))

(define-command (build-os-command arguments)
  ((invoke "build-os")
   (category 'deployment)
   (synopsis "Build Guix System")
   (help "[SYSTEMS] ...
Build all Guix Systems in this repository or only those matching SYSTEMS."))
  (for-each-system "BUILD OS"
                   (lambda (name)
                     `("system" "build" ,(config-path name)
                       ,@(if (dry-build?) '("--no-grafts" "--dry-run") '())
                       ,@%build-options))
                   (filter literate-config-build?
                           (systems-from-arguments arguments))))

(define-command (deploy-os-command arguments)
  ((invoke "deploy-os")
   (category 'deployment)
   (synopsis "Deploy Guix System")
   (help "[SYSTEMS] ...
Deploy all Guix Systems in this repository or only those matching SYSTEMS."))
  (for-each-system "DEPLOY OS"
                   (lambda (name)
                     `("deploy" ,(config-deploy name)
                       ,@(if (dry-build?) '("--no-grafts" "--dry-run") '())
                       ,@(if #%?CMD
                             `(,@%build-options "-x" "--" "sh" "--login" "-c" ,#%?CMD)
                             %build-options)))
                   (filter literate-config-deploy?
                           (systems-from-arguments arguments))))

(define-command (build-iso-command arguments)
  ((invoke "build-iso")
   (category 'deployment)
   (synopsis "Build Live ISO")
   (help "[VARIANTS] ...
Build all Guix System Live ISOs in this repository or only those matching \
VARIANTS, saving the results under dist/."))
  (every identity
         (map-in-order
          (lambda (variant)
            (let ((iso (in-vicinity "dist" (image-name variant))))
              (print-header "BUILD ISO" iso)
              ($guix `("repl" "--" "scripts/build-image.scm" ,iso ,(image-source variant)
                       ,@(if (dry-build?) '("--no-grafts" "--dry-run") '())
                       "--image-type=iso9660"
                       "--load-path=config/live/modules"
                       ,@%build-options)
                     #:channels "config/live/channels.lock")))
          (images-from-arguments arguments))))


;;;
;;; Entry point.
;;;

(blueprint
  (configuration
   (configuration
     (variables
      (list (variable
              (name "CMD")
              (value #f)
              (hint "Deployment command for 'guix deploy'"))
            (variable
              (name "URL")
              (value "https://bordeaux.guix.gnu.org https://ci.guix.gnu.org")
              (hint "Substitute server URLs"))))))
  (buildables
   (map literate-config->buildable %systems))
  (commands
   (list update-command
         extension-graph-command
         shepherd-graph-command
         build-os-command
         deploy-os-command
         build-iso-command)))

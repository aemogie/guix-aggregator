;;; SPDX-License-Identifier: GPL-3.0-or-later
;;; Copyright © 2026 Hilton Chain <hako@ultrarare.space>

(use-modules (srfi srfi-19)
             (guix packages)
             (guix scripts pull)
             (nonguix)
             (gnu)
             (gnu system install)
             (gnu system locale)
             (rosenthal services file-systems)
             (gnu packages guile)
             (gnu packages package-management)
             (gnu packages shells)
             (gnu packages texinfo))


;;;
;;; Parameters
;;;

(current-guix-package
 (package
   (inherit (guix-for-channels
             (channel-list '((channel-file . "config/live/channels.lock")))))
   (propagated-inputs (package-propagated-inputs guix))))


;;;
;;; Operating system
;;;

(define %installation-os
  (make-installation-os
   #:efi-only? (string=? (%current-system) "aarch64-linux")))

(operating-system
  (inherit %installation-os)
  (host-name "live-system")
  (label (format #f "Guix System installation (~a build)"
                 (date->string (current-date) "~Y-~m-~d")))
  (kernel linux)
  (firmware
   (cons* linux-firmware
          (operating-system-firmware %installation-os)))
  (kernel-arguments %default-kernel-arguments)
  (users
   (cons* (user-account
            (inherit %root-account)
            (shell (file-append fish "/bin/fish")))
          %base-user-accounts))

  (packages
   (append (specifications->packages
            '(;; CLI utilities.
              "curl"
              "file"
              "git"
              "gnupg"
              "mosh"
              "ncurses"
              "rsync"
              "unzip"))
           (load "scripts.scm")
           (operating-system-packages %installation-os)))

  (services
   (cons* (service zfs-service-type
            (zfs-configuration
             (auto-mount? #f)))

          ;; Set up Nonguix channel in /etc/guix/channels.scm and enable its
          ;; substitutes.
          (simple-service 'nonguix-setup guix-service-type
            (guix-extension
              (channels %nonguix-channels)
              (authorized-keys %nonguix-keys)
              ;; NOTE: `cache-cdn' is experimental, for now use it by default
              ;; for the installation image only.
              (substitute-urls (list "https://cache-cdn.guix.moe"))))

          ;; Modified from `installation-os', with our own examples.
          (service gc-root-service-type
            (cons* (load "examples/bare-bones.scm")
                   (libc-utf8-locales-for-target)
                   texinfo
                   guile-3.0
                   %default-locale-libcs))

          (simple-service 'configuration-template etc-service-type
            `(("configuration" ,(local-file "examples" #:recursive? #t))))

          (modify-services (operating-system-user-services %installation-os)
            (delete (@@ (gnu system install) configuration-template-service-type))
            (delete gc-root-service-type))))

  (privileged-programs %default-privileged-programs))

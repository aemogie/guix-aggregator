; SPDX-FileCopyrightText: 2023 Fredrik Salomonsson <plattfot@posteo.net>
;
; SPDX-License-Identifier: GPL-3.0-or-later

(define-module (anon home services waybar)
  #:use-module ((guix licenses) #:prefix license:)

  #:use-module (gnu)
  #:use-module (gnu packages)

  #:use-module (gnu home services)

  #:use-module (gnu services configuration)
  #:use-module (gnu services)

  #:use-module (guix build-system copy)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix records)
  #:use-module (guix utils)

  #:export (home-waybar-service-type
            home-waybar-configuration))

(use-package-modules window-management)

(define list-of-file-likes?
  (list-of file-like?))
(define-maybe file-like)
(define-maybe boolean)


(define-configuration/no-serialization home-waybar-configuration
  (waybar
   (file-like waybar)
   "")
  (config
   maybe-file-like
   "")
  (style
   maybe-file-like
   ""))

(define %home-waybar-xdg-config
  (match-record-lambda <home-waybar-configuration>
      (config style)
    `(,@(if (maybe-value-set? config)
            `(("waybar/config.jsonc" ,config))
            '())
      ,@(if (maybe-value-set? style)
            `(("waybar/style.css" ,style))
            '()))))

;; (define %home-waybar-shepherd
;;   (match-record-lambda <home-waybar-configuration>
;;       (waybar)
;;     (list (shepherd-service
;;             (documentation "Start waybar.")
;;             (provision '(waybar))
;;             (requirement '(graphical-session))
;;             (start
;;              #~(lambda args
;;                  ((make-forkexec-constructor
;;                    (list #$(file-append waybar "/bin/waybar"))
;;                    ;; Inherit graphical session environment.
;;                    #:environment-variables (environ))
;;                   args)))
;;             (stop #~(make-kill-destructor))))))

(define home-waybar-service-type
  (service-type
    (name 'home-waybar-service)
    (extensions
     (list (service-extension home-xdg-configuration-files-service-type
                              %home-waybar-xdg-config)))
           ;; (service-extension home-shepherd-service-type
           ;;                    %home-waybar-shepherd)
           ;; (service-extension home-graphical-session-service-type
           ;;                    (const 'wayland))))
    (default-value (home-waybar-configuration))
    (description "Run waybar, a status bar for Wayland compositors.")))

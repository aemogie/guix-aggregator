;; SPDX-License-Identifier: GPL-3.0-or-later
;; Copyright © 2021-2025 Nicolas Graves <ngraves@ngraves.fr>

;; I embraced system crafting for long-term resilience and efficiency reasons.
;; This repository is a resource for cherry-picking code snippets and holds all
;; my configs, made clean and compact by RDE and GNU Guix.

;; To develop Guix/RDE rapidly, I use local repositories and tooling.
;; This file uses a dispatch to work with several commands: guix rde/home/system
;; See used channels at ./channels.scm
;; Tip: to sign commits when broken: `git --no-gpg-sign'

(use-modules (ice-9 ftw)
             (ice-9 popen)
             (ice-9 rdelim)
             (srfi srfi-1)
             (srfi srfi-2)
             (srfi srfi-26)

             (guix build utils)
             (guix derivations)
             (guix download)
             (guix gexp)
             (guix git-download)
             (guix monads)
             (guix packages)
             (guix store)

             ((gnu services) #:select (simple-service))

             ((guix packages) #:select (origin base32 package))
             (guix records)
             ((guix ui) #:select (with-error-handling))
             ((guix utils) #:select (readlink*))
             ((gnu services) #:select (simple-service etc-service-type service))
             (guix build-system channel)
             (guix build-system font)
             (gnu packages fonts))

;; Modules depending on more than guix.
(use-modules (rde features)
             (rde packages)
             (rde containers)
             (rde home services emacs)
             (growl-at features)
             (guix-rde emacs shepherd))

(eval-when (eval load compile)
  (begin
    (define (name->feature-module name)
      `(rde features ,(string->symbol name)))
    (define %feature-modules
      (map (compose name->feature-module (cut string-drop-right <> 4))
           (scandir (find directory-exists?
                          (map (cut string-append <> "/rde/features")
                               %load-path))
                    (cut string-suffix? ".scm" <>))))

    ((@@ (gnu) %try-use-modules) %feature-modules #f (const #t))))

(define-syntax-rule (or@ module name)
  "Like (@ MODULE NAME), but returns #f instead of error if it fails."
  (false-if-exception (module-ref (resolve-module 'module) 'name)))

(define cwd (dirname (current-filename)))

;; The home of %user, not $HOME: `sudo guix system reconfigure' evaluates the
;; home features too, with root's HOME.
(define (find-home str)
  (let ((sane-str (if (string-prefix? "~" str)
                      (string-append (passwd:dir (getpwnam %user))
                                     (string-drop str 1))
                      str)))
    (if (file-exists? sane-str)
        sane-str
        (error (format #f "Could not find '~a' on this machine." sane-str)))))

(use-modules
 ;; Modules for make.
 (srfi srfi-1) (srfi srfi-9 gnu) (srfi srfi-71) (srfi srfi-26) (git)
 (ice-9 match) (ice-9 textual-ports) (ice-9 popen)
 (guix gexp) (guix build utils) (guix channels) (guix records)
 (gnu home) (gnu system)
 (gnu system image) ((gnu image) #:hide (partition))
 ;; ((rde features) #:select (rde-config-home-environment
                           ;; rde-config-operating-system))
 ((guix profiles) #:select (manifest-entries
                            manifest-entry-properties
                            %profile-directory
                            profile-manifest
                            generation-number
                            generation-file-name))
 ((guix store) #:select (with-store run-with-store
                          %store-monad mapm/accumulate-builds))

 ;; Modules for machine helpers.
 (guix records)
 (srfi srfi-1) (ice-9 popen) (ice-9 rdelim) (ice-9 match)
 (gnu system) (gnu system file-systems) (gnu system mapped-devices)
 (gnu system uuid)
 (gnu packages linux)

 ;; Modules for config.
 (ice-9 popen) (ice-9 rdelim)
 (srfi srfi-1) (ice-9 match)
 (gnu system)
 ((guix build utils) #:select (find-files))
 ((gnu packages) #:select (specification->package specifications->packages))
 ((gnu services) #:select (simple-service etc-service-type service))
 ((guix download) #:select (url-fetch url-fetch/zipbomb))
 ((guix packages) #:select (origin base32 package))
 ((guix ui) #:select (with-error-handling))
 ((guix utils) #:select (readlink*))
 (guix build-system channel)
 (guix build-system font) (gnu packages fonts)
 (guix gexp) (guix packages) (guix git-download) (guix git) (guix monads)
 (guix scripts system) (guix scripts system reconfigure) (gnu bootloader)

 ;; Modules for live config

 ;; Other modules.
 (gnu services)
 (gnu system file-systems)
 (gnu packages emacs-xyz)
 (gnu home services)
 ;; (gnu home services guix)
 ;; (gnu home services ssh)
 (guix derivations))

(use-modules
 (rde features)
 (rde features system)
 ((rde packages) #:select (strings->packages))
 (rde home services emacs)
 (contrib features emacs-xyz)
 (contrib features age)
 (contrib features voice-typing))

(use-modules (gnu home-services ssh)
             (gnu services security)
             (gnu services ssh)
             (guix scripts offload))

(define config-file
  (string-append (dirname (current-filename)) "/configuration.scm"))

(define btrbk-conf
  (string-append (dirname (current-filename)) "/files/btrbk.conf"))

(define %user "graves")


(use-modules (gnu services base))

(define (feature-more-substitutes)
  (feature-custom-services
   #:feature-name-prefix 'more-substitutes
   #:system-services
   (list
    (simple-service 'more-substitutes guix-service-type
      (guix-extension
        (substitute-urls (list "https://substitutes.nonguix.org"
                               "https://guix.bordeaux.inria.fr"))
        (authorized-keys
         (list
          (origin
            (method url-fetch)
            (uri "https://substitutes.nonguix.org/signing-key.pub")
            (sha256
             (base32
              "0j66nq1bxvbxf5n8q2py14sjbkn57my0mjwq7k1qm9ddghca7177")))
          (origin
            (method url-fetch)
            (uri "https://guix.bordeaux.inria.fr/signing-key.pub")
            (sha256
             (base32
              "056cv0vlqyacyhbmwr5651fzg1icyxbw61nkap7sd4j2x8qj7ila"))))))))))

(define (feature-mglru)
  "Enable the multi-generational LRU page reclaim at boot: compiled in but
off by default, and only switchable through sysfs, not a kernel argument."
  (feature-custom-services
   #:feature-name-prefix 'mglru
   #:system-services
   (list (simple-service 'mglru (@ (gnu services shepherd)
                                   shepherd-root-service-type)
           (list ((@ (gnu services shepherd) shepherd-service)
                  (provision '(mglru))
                  (requirement '(file-systems))
                  (one-shot? #t)
                  (documentation "Enable the multi-generational LRU.")
                  (start #~(lambda _
                             (call-with-output-file
                                 "/sys/kernel/mm/lru_gen/enabled"
                               (lambda (port) (display "y" port)))
                             #t))))))))

(define (feature-sudoers-for-guix-deploy)
  (feature-custom-services
   #:feature-name-prefix 'sudoers-extra-for-guix-deploy
   #:system-services
   (list (simple-service 'sudoers-extra-for-guix-deploy
             (@ (rde system services admin) sudoers-service-type)
           (list (string-append %user " ALL= NOPASSWD: ALL"))))))


(define (script-from-template name template . args)
  "Return an executable script NAME made by formatting the TEMPLATE file with
ARGS, one per ~a; ARGS may be strings, file-like objects or gexps."
  (computed-file
   name
   #~(begin
       (use-modules (ice-9 textual-ports))
       (call-with-output-file #$output
         (lambda (port)
           (apply format port
                  (call-with-input-file #$template get-string-all)
                  (list #$@args))))
       (chmod #$output #o555))))

;; mount-k / umount-k: the ministry share cgdd.sevs (Windows K:) at ~/K.
;; Only reachable through the Windows hotspot NetworkManager profile
;; ministry-hotspot-wifi, whose static routes and DNS routing domains
;; (resolved by NM's dnsmasq) are in passage, see feature-network-profiles.
;; sudo still asks for the password on this machine.
(define (feature-mount-k)
  (define bash (file-append (@ (gnu packages bash) bash) "/bin/bash"))
  (define coreutils (@ (gnu packages base) coreutils))

  (define (bin-path . packages)
    #~(string-join (map (lambda (dir) (string-append dir "/bin:" dir "/sbin"))
                        (list #$@packages))
                   ":"))

  (define mount-k-root
    (script-from-template
     "mount-k-root" (local-file "files/mount-k-root.in")
     bash (bin-path coreutils (@ (gnu packages samba) cifs-utils))))

  (define mount-k
    (script-from-template
     "mount-k" (local-file "files/mount-k.in")
     bash
     (bin-path coreutils
               (@ (gnu packages base) grep)
               (@ (gnu packages base) glibc)              ; getent
               (@ (gnu packages linux) iproute)
               (@ (gnu packages linux) util-linux)        ; mountpoint
               (@ (gnu packages password-utils) pass-age))
     mount-k-root))

  (define umount-k
    (script-from-template
     "umount-k" (local-file "files/umount-k.in")
     bash (bin-path (@ (gnu packages linux) util-linux))))

  (feature-custom-services
   #:feature-name-prefix 'mount-k
   #:home-services
   (list (simple-service 'mount-k-commands home-files-service-type
           `((".local/bin/mount-k" ,mount-k)
             (".local/bin/umount-k" ,umount-k))))))

;; Network profiles that follow me across machines and reinstalls.  Each one
;; is a whole NetworkManager or iwd keyfile, secrets included, age-encrypted
;; in passage as network/nm/NAME.nmconnection.age or network/iwd/FILE.age:
;; passage is private, this repository is public, and SSIDs, routes and asset
;; tags say too much.  At login, a PAM hook decrypts them with my key and
;; hands them to network-profiles-install, run as root through a NOPASSWD
;; sudo rule.  It installs them as managed-NAME.nmconnection and iwd files,
;; leaves the ones edited in place (nmcli, nm-applet) alone with a warning,
;; and removes the ones gone from passage.  Profiles made by hand are never
;; touched; promote one with network-profile-adopt.  After editing passage,
;; run network-profiles-sync [--force]; it logs to
;; ~/.local/state/network-profiles.log, and at login to the PAM hooks log.
(define* (network-profiles-features #:key passage-directory age-identity)
  (define age (@ (gnu packages golang-crypto) age))
  (define network-manager (@ (gnu packages gnome) network-manager))
  (define coreutils (@ (gnu packages base) coreutils))
  (define sudo "/run/privileged/bin/sudo")

  (define (bin-path . packages)
    #~(string-join (map (lambda (dir) (string-append dir "/bin"))
                        (list #$@packages))
                   ":"))

  (define install
    (program-file
     "network-profiles-install"
     #~(begin
         (define %nm-directory "/etc/NetworkManager/system-connections")
         (define %iwd-directory "/var/lib/iwd")
         (define %state-file "/var/lib/network-profiles/hashes")
         (define %nmcli #$(file-append network-manager "/bin/nmcli"))
         (define %sha256sum #$(file-append coreutils "/bin/sha256sum"))
         (load #$(local-file "files/network-profiles-install.scm")))))

  (define sync
    ((@ (rde system pam-hooks) pam-hook-program)
     "network-profiles-sync"
     #~(let* ((scandir (@ (ice-9 ftw) scandir))
              (open-pipe* (@ (ice-9 popen) open-pipe*))
              (close-pipe (@ (ice-9 popen) close-pipe))
              (read-line (@ (ice-9 rdelim) read-line))
              (network (string-append #$passage-directory "/network"))
              (force? (member "--force" (cdr (command-line))))
              (log-file (home-file ".local/state/network-profiles.log"))
              (kinds '("nm" "iwd")))

         (define (entries directory predicate)
           (or (scandir directory predicate) '()))

         (define (staged staging kind)
           (string-append staging "/" kind))

         (define (clean-up staging)
           (for-each
            (lambda (kind)
              (let ((directory (staged staging kind)))
                (when (file-exists? directory)
                  (for-each (lambda (file)
                              (delete-file (string-append directory "/" file)))
                            (entries directory
                                     (lambda (file)
                                       (not (member file '("." ".."))))))
                  (rmdir directory))))
            kinds)
           (rmdir staging))

         (define (decrypt staging kind)
           (let ((source (string-append network "/" kind)))
             (mkdir (staged staging kind) #o700)
             (when (file-exists? source)
               (for-each
                (lambda (entry)
                  (unless (zero? (system* #$(file-append age "/bin/age")
                                          "--decrypt"
                                          "--identity" #$age-identity
                                          "--output"
                                          (string-append
                                           (staged staging kind) "/"
                                           (string-drop-right entry 4))
                                          (string-append source "/" entry)))
                    (error "cannot decrypt" (string-append source "/" entry))))
                (entries source (lambda (file)
                                  (string-suffix? ".age" file)))))))

         (define (install staging)
           (mkdir-p (dirname log-file))
           (let ((port (apply open-pipe* OPEN_READ
                              #$sudo "--non-interactive" "--" #$install
                              (append (if force? '("--force") '())
                                      (list staging))))
                 (log (open-file log-file "a")))
             (let loop ()
               (let ((line (read-line port)))
                 (unless (eof-object? line)
                   ;; Lines are "LEVEL: MESSAGE".
                   (match (string-index line #\:)
                     (#f (hook-log "info" "~a" line))
                     (i (hook-log (substring line 0 i) "~a"
                                  (string-trim (substring line (+ i 1))))))
                   (format log "~a ~a~%"
                           (strftime "%Y-%m-%dT%H:%M:%S%z"
                                     (localtime (current-time)))
                           line)
                   (loop))))
             (close-port log)
             (let ((code (or (status:exit-val (close-pipe port)) 128)))
               (unless (zero? code)
                 (error "network-profiles-install failed, exit code" code)))))

         ;; Without it (passage not there yet), installing would remove
         ;; every managed profile.
         (unless (file-is-directory? network)
           (error "no network directory in passage" network))
         (umask #o077)
         (let ((staging (mkdtemp "/tmp/network-profiles-XXXXXX")))
           (dynamic-wind
             (const #t)
             (lambda ()
               (for-each (lambda (kind) (decrypt staging kind)) kinds)
               (install staging))
             (lambda ()
               (clean-up staging)))))))

  (define adopt
    (script-from-template
     "network-profile-adopt" (local-file "files/network-profile-adopt.in")
     (file-append (@ (gnu packages bash) bash) "/bin/bash")
     (bin-path coreutils
               (@ (gnu packages base) grep)
               (@ (gnu packages base) sed)
               (@ (gnu packages gawk) gawk)
               (@ (gnu packages version-control) git-minimal)
               (@ (gnu packages ssh) openssh)    ; ssh-keygen, to sign commits
               age
               network-manager)
     passage-directory
     (string-append age-identity ".pub")
     sync))

  (list
   (feature-custom-services
    #:feature-name-prefix 'network-profiles
    #:home-services
    (list (simple-service 'network-profiles-commands home-files-service-type
            `((".local/bin/network-profiles-sync" ,sync)
              (".local/bin/network-profile-adopt" ,adopt))))
    #:system-services
    (list (simple-service 'network-profiles-sudoers
              (@ (rde system services admin) sudoers-service-type)
            (list #~(string-append #$%user " ALL=(root) NOPASSWD: "
                                   #$install)))))
   (((@ (rde features linux) make-pam-hooks-feature)
     'network-profiles-pam-hooks)
    #:on-login sync)))


;; Machine record and %current-machine
(define-record-type* <machine> machine make-machine
  machine?
  this-machine
  (name machine-name)                                    ; string
  (efi machine-efi                                       ; string
       (default #f))
  (encrypted-uuid-mapped machine-encrypted-uuid-mapped   ; maybe-uuid
                         (default #f))
  (btrfs-layout machine-btrfs-layout                     ; alist
                (default (root-impermanence-btrfs-layout)) (delayed))
  (architecture machine-architecture                     ; string
                (default "x86_64-linux"))
  (firmware machine-firmware                             ; list of packages
            (delayed)
            (default '()))
  (nvidia? machine-nvidia?                               ; boolean
           (default #f))
  (desktop? machine-desktop?                             ; boolean
            (default #f))
  (offload? machine-offload?                             ; boolean
            (default #f))
  ;; Windows Subsystem for Linux: no disk or kernel of its own, an ssh daemon
  ;; reached only through a tunnel (feature-wsl-ssh-tunnel).
  (wsl? machine-wsl?                                     ; boolean
        (default #f))
  ;; Extra kernel configuration lines, as accepted by customize-linux's
  ;; #:configs, e.g. "CONFIG_PAGE_TABLE_CHECK=y" or
  ;; "# CONFIG_FOO is not set".  Non-empty means building the kernel
  ;; locally: no substitutes.
  (kernel-build-options machine-kernel-build-options     ; list of strings
                        (default '()))
  ;; SSH key identifying the ssh daemon, found in /etc/ssh/ssh_host_ed25519_key.pub
  (ssh-host-key machine-ssh-host-key                     ; string
                (default #f))
  ;; SSH key used to connect between machines (as in ssh -i).
  (ssh-privkey-location machine-ssh-privkey-location     ; string
                        (default #f))
  (ssh-pubkey machine-ssh-pubkey                         ; string
              (default #f))
  ;; key to authentify archives, found in /etc/guix/signing-key.pub
  (guix-pubkey machine-guix-pubkey                         ; string
               (default #f)))

(define %machines
  (list
   (machine (name "20xwcto1ww")
            (efi "/dev/nvme0n1p1")
            (encrypted-uuid-mapped "9dbcac0f-e5bd-45fc-a7f2-5841c5ea71b9")
            (btrfs-layout (append '(;;(data . "/data")
                                    (nix . "/nix")
                                    (btrbk_snapshots . "/btrbk_snapshots")
                                    ;; Necessary for SSH authentication.
                                    (etc@childhurd . "/etc/childhurd"))
                                  root-impermanence-btrfs-layout
                                  home-impermanence-para-btrfs-layout))
            (desktop? #t)
            (offload? #f)
            (ssh-host-key "\
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAID3dDHB5z2hr6ngtjj7TvXzbovUdhGzAODifATQdSJN5")
            (ssh-privkey-location
             (string-append "/home/" %user "/.local/share/ssh/id_ed25519"))
            (ssh-pubkey "\
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJENtxo6OSdamVVqPlvwBrI5QLe4Wj4244cf51ubp/Uh")
            (guix-pubkey "\
E5DD64BC1FC283D096D6AD9E2049892130043C7DD38B79A49E169FC43D4CD937")
            (firmware
             (filter-map identity
                         (list
                          (or@ (nongnu packages linux) iwlwifi-firmware)
                          (or@ (nongnu packages linux) ibt-hw-firmware)
                          ;; Tiger Lake DMC: display runtime power management.
                          (or@ (nongnu packages linux) i915-firmware)
                          ;; RTL8153B NIC in the ThinkPad USB-C Dock Gen2.
                          (or@ (nongnu packages linux) realtek-firmware)))))
   (machine (name "2325k55")
            (efi "/dev/sda1")
            (encrypted-uuid-mapped "824f71bd-8709-4b8e-8fd6-deee7ad1e4f0")
            (btrfs-layout (cons* '(home . "/home") root-impermanence-btrfs-layout))
            (firmware (or (and=> (or@ (nongnu packages linux) iwlwifi-firmware)
                                 list)
                          '()))
            (desktop? #t)
            (offload? #f)
            (ssh-host-key "\
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM+hUmwvYmS8BC2HupASOnn88gLkeeZli7b+ji6Wz/M4")
            (ssh-privkey-location
             (string-append "/home/" %user "/.ssh/id_ed25519"))
            (ssh-pubkey "\
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPpGldYnfml+ffHz8EuYMUoHXivuhTKzkdUYcIP/f1Bk")
            (guix-pubkey "\
F69F31102C65DCE9CC25029F21D1D5DCC2CA312600F5A68A86F9CD6F0AAE90D0"))
   (machine (name "optiplex")
   ;; Might use r8169 module but it works fine without, use linux-libre then.
            (efi "/dev/sda1")
            (encrypted-uuid-mapped "07bfebe6-20b0-4bf4-ae82-f5ab790a1bf0")
            (btrfs-layout (cons* '(home . "/home") root-impermanence-btrfs-layout))
            (desktop? #f)
            (offload? #f)
            (ssh-host-key "\
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIQPKzYGxm2U7EpTRHDO2sKV8P+VPIkVayz/TRp2F4Pn")
            (ssh-privkey-location
             (string-append "/home/" %user "/.ssh/id_ed25519"))
            (ssh-pubkey "\
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIL4eWCzw1QyKx2J5xvL5okysfIeFN6I+lCpUCTx5kUg0")
            (guix-pubkey "\
D4948F399C2E07238E6701F65F472D42AD86324C51D38A0FB48FA253D5A2F9AB"))
   (machine (name "wsl")
            (wsl? #t)
            ;; Logs into the others; only %wsl-tunnel-machine logs into it.
            (ssh-host-key "\
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIP9BlnOGiBergTS3p2BwKDhJSJrc6fdlEgPYRDi6pM+y")
            (ssh-privkey-location
             (string-append "/home/" %user "/.local/share/ssh/id_ed25519"))
            (ssh-pubkey "\
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILqZvQXjJJx6oW4345m9RWxq4VXYf0qEgcJp+RzWVGRL"))))

(define (running-on-wsl?)
  (let ((file "/proc/sys/kernel/osrelease"))
    (and (file-exists? file)
         (string-contains-ci (call-with-input-file file read-line)
                             "microsoft"))))

(define (product-name)
  (let ((file "/sys/devices/virtual/dmi/id/product_name"))
    (if (file-exists? file)
        (let ((raw-name (call-with-input-file file read-line)))
          (string-downcase (car (string-split raw-name #\ ))))
        (error (string-append file " doesn't exist!")))))

;; DOTS_MACHINE selects another machine than the running one, e.g. to build
;; the wsl profile from the laptop.
(define %current-machine
  (make-parameter
   (let ((name (or (getenv "DOTS_MACHINE")
                   (and (running-on-wsl?) "wsl")
                   (product-name))))
     (or (find (lambda (in) (equal? name (machine-name in)))
               %machines)
         (error (format #f "No machine is named '~a'." name))))))


;;; Live systems.
(define my-installation-os
  (delay
    (begin
      (use-modules (rde features)
                   (rde features base)
                   (rde features keyboard)
                   (rde features system)
                   (rde features linux)
                   (gnu services networking)
                   (gnu system install)
                   (nongnu packages linux)
                   (rde packages)
                   (gnu services)
                   (guix-submodule channels))
      (rde-config-operating-system
       (rde-config
        (initial-os installation-os)
        (features
         (list
          (feature-keyboard
           #:keyboard-layout
           (keyboard-layout "fr" "," #:options '("caps:escape")))
          (feature-hidpi)
          (feature-kernel
           #:kernel linux
           #:firmware (or (and=> (or@ (nongnu packages linux) linux-firmware)
                                 list)
                          '()))
          (feature-base-packages
           #:system-packages
           (strings->packages "git" "zip" "unzip" "curl"
                              "exfat-utils" "fuse-exfat" "ntfs-3g"))
          (feature-custom-services
           #:feature-name-prefix 'live
           #:system-services
           (list
            (simple-service
             'channels-and-sources
             etc-service-type
             `(("guix/channels.scm"
                ,(scheme-file
                  "channels.scm"
                  `(list
                    ,@(map channel-instance->sexp*
                           (submodules-dir->channel-instances
                            "channels"
                            #:type '(branch . (or "origin/master" "origin/main")))))))))
            (service wpa-supplicant-service-type)
            (service network-manager-service-type)
            (service (@@ (gnu system install) cow-store-service-type) 'mooh!)))
          (feature-shepherd)
          (feature-base-services)
          (feature-more-substitutes))))))))

(when (string= (machine-name (%current-machine)) "20xwcto1ww")
  (use-modules (gnu packages emacs-xyz)
               (rde packages emacs-xyz)
               (contrib features age)
               (contrib features emacs-xyz)
               (contrib features task-runners)))


;; Privacy without GNUPG: currently using age with ssh and git commit signing. ;; TODO more details later.
;; Tip: sign outside git with ssh: `ssh-keygen -Y sign -n "file" -f /.ssh/id_ed25519_sk < "${file_to_sign}" > "${file_to_sign}.asc"'

(define %user-features
  (list
   (feature-user-info
    #:user-name %user
    #:full-name "Nicolas Graves"
    #:email "ngraves@ngraves.fr"
    #:user-initial-password-hash
    "$6$zds6yx8zRvS3Oo7L$yM0SRwidUNhq3bsaqpvbizCQKhpJWqr5eWtzOQJYzH5jshGygfGn/apoZL6zVXYc5Yr9/TguaCRu9Sk5lEyKE0"
    #:emacs-advanced-user? #t)
   (feature-keyboard
    #:keyboard-layout
    (keyboard-layout "fr" "," #:options '("caps:escape")))))


;;; Desktop management
(define (get-desktop-features)
  (define background
    (origin
      (method url-fetch)
      (uri "https://pour-un-reveil-ecologique.org/media/images/fond_pre.original.jpg")
      (file-name "fond_pre.jpg")
      (sha256 (base32 "03rn4fw9j31s7hl635q872hzxj4bj5m9hkjd4iqzl8z4lk0n9iiy"))))
  (list
   (feature-hidpi)
   (feature-guile-completion)
   (feature-gtk3
    #:cursor-theme (make-theme "Adwaita"
                               (@ (gnu packages gnome) adwaita-icon-theme)))
   (feature-wayland-cursor #:size 36)
   (feature-wayland-clipboard)
   (feature-sway
    #:primary-wayland-compositor? #t
    #:xwayland? #f
    #:extra-config
    `((bindsym
       --to-code
       (;; ($mod+w exec chromium --remote-debugging-port=9222)
        ;; ($mod+Shift+w exec chromium --incognito --remote-debugging-port=9222)
        ($mod+Shift+m exec killall mpv)
        ;; Prompt for a name for the focused workspace, kept as
        ;; "<number>:<name>" so `workspace number N' still reaches it.
        ;; An empty answer resets it to the bare number.
        ($mod+F2 exec
                 ,(program-file
                   "sway-rename-workspace"
                   #~(begin
                       (use-modules (ice-9 popen) (ice-9 rdelim))
                       (define (output-of command)
                         (let* ((port (open-input-pipe command))
                                (line (read-line port)))
                           (close-pipe port)
                           (if (eof-object? line) "" line)))
                       (let ((number
                              (output-of
                               (string-append
                                "swaymsg -t get_workspaces -r | "
                                #$(file-append (@ (gnu packages web) jq)
                                               "/bin/jq")
                                " '.[] | select(.focused).num'")))
                             (name
                              (output-of
                               (string-append
                                #$(file-append (@ (gnu packages xdisorg) bemenu)
                                               "/bin/bemenu")
                                " -p workspace: </dev/null"))))
                         (system* "swaymsg" "rename" "workspace" "to"
                                  (if (string-null? name)
                                      number
                                      (string-append number ":" name)))))))))

      ,@(append-map
         (lambda (previous-key key number)
           `((unbindsym ,(format #f "$mod+~a" previous-key))
             (unbindsym ,(format #f "$mod+Shift+~a" previous-key))
             (bindsym ,(format #f "$mod+~a" key)
                      workspace number ,number)
             (bindsym ,(format #f "$mod+Shift+~a" key)
                      move container to workspace number ,number)))
         (append (iota 9 1) '(0))
         '(ampersand
           eacute
           quotedbl
           apostrophe
           parenleft
           minus
           egrave
           underscore
           ccedilla
           agrave)
         (iota 10 1))

      ;; $mod+minus is workspace 6 on AZERTY; use ² for the scratchpad.
      ;; feature-sway binds minus with --to-code, which a plain bindsym
      ;; doesn't override, so unbind it with the same flag.
      (unbindsym --to-code $mod+minus)
      (unbindsym --to-code $mod+Shift+minus)
      (bindsym --to-code $mod+Shift+twosuperior move scratchpad)
      (bindsym --to-code $mod+twosuperior scratchpad show)

      (exec wlsunset -l 48.86 -L 2.35 -T 6500 -t 3000)

      (workspace_auto_back_and_forth yes)
      (focus_follows_mouse no)
      (smart_borders on)
      (title_align center)

      (output * bg ,background fill)

      (for_window "[app_id=\"^.*\"]" inhibit_idle fullscreen)
      (for_window "[app_id=\"wl-dmenu\"]" floating enable)

      (for_window
       "[title=\"^(?:Open|Save) (?:File|Folder|As).*\"]"
       floating enable, resize set width 70 ppt height 70 ppt)

      ;; (bindswitch --reload --locked lid:on exec /run/setuid-programs/swaylock)
      ;; (bindsym $mod+Shift+o ,#~"[floating]" kill)
      (input type:touchpad
             ;; TODO: Move it to feature-sway or feature-mouse?
             ( ;; (natural_scroll enabled)
              (tap enabled)))))
   (feature-kanshi
    #:extra-config
    `((output "\"Acer Technologies B226HQL LXYEE0118508\""
              alias $dock-external)
      (output "\"Philips Consumer Electronics Company PHL 243V7 UHB2233019298\""
              alias $right-external)
      (output "\"Philips Consumer Electronics Company PHL 241V8 0x0000386B\""
              alias $philips-external)
      (output "\"Philips Consumer Electronics Company PHL 243V7 0x000048D4\""
              alias $left-external)
      (output "\"Philips Consumer Electronics Company PHL 243V7 UHB2233017111\""
              alias $top-external)
      (output "\"Fujitsu Siemens Computers GmbH B22W-7 LED YV6W056492\""
              alias $fujitsu-external)
      ;; Must come before `docked', which matches any HDMI-A-1 display.
      (profile docked-hdmi-fujitsu
       ;; The B22W-7 is 1680x1050, not 1080p.  Keep it above the laptop panel.
       ((output $fujitsu-external enable mode "1680x1050@60Hz"
                position "0,0" scale 1)
        (output eDP-1 enable mode "3840x2400@60Hz"
                position "0,1050" scale 2)))
      (profile docked
       ;; HDMI-A-1 is above eDP-1.
       ((output HDMI-A-1 enable mode "1920x1080@60Hz"
                position "0,0" scale 1)
        (output eDP-1 enable mode "3840x2400@60Hz"
                position "0,1080" scale 2)))
      (profile docked-displayport
       ;; Keep the dock display above the laptop panel.
       ((output $dock-external enable mode "1920x1080@60Hz"
                position "0,0" scale 1)
        (output eDP-1 enable mode "3840x2400@60Hz"
                position "0,1080" scale 2)))
      (profile docked-displayport-philips
       ;; Keep the dock display above the laptop panel, with the Philips
       ;; display to the right of the dock display.
       ((output $dock-external enable mode "1920x1080@60Hz"
                position "0,0" scale 1)
        (output $philips-external enable mode "1920x1080@60Hz"
                position "1920,0" scale 1)
        (output eDP-1 enable mode "3840x2400@60Hz"
                position "0,1080" scale 2)))
      (profile docked-top-displayport
       ;; Keep the external display above the laptop panel.
       ((output $top-external enable mode "1920x1080@60Hz"
                position "0,0" scale 1)
        (output eDP-1 enable mode "3840x2400@60Hz"
                position "0,1080" scale 2)))
      (profile docked-dual-displayport
       ;; Match the displays by EDID identity because the dock's DP connector
       ;; names change depending on kernel probe and device creation order.
       ;; Keep the laptop panel below the left external display.
       ((output $left-external enable mode "1920x1080@60Hz"
                position "0,0" scale 1)
        (output $right-external enable mode "1920x1080@60Hz"
                position "1920,0" scale 1)
        (output eDP-1 enable mode "3840x2400@60Hz"
                position "0,1080" scale 2)))
      (profile docked-triple-displayport
       ;; Same as docked-dual-displayport, with the extra Philips display to
       ;; the left of the two others.  The laptop panel is below the center
       ;; display.
       ((output $philips-external enable mode "1920x1080@60Hz"
                position "0,0" scale 1)
        (output $left-external enable mode "1920x1080@60Hz"
                position "1920,0" scale 1)
        (output $right-external enable mode "1920x1080@60Hz"
                position "3840,0" scale 1)
        (output eDP-1 enable mode "3840x2400@60Hz"
                position "1920,1080" scale 2)))
      (profile mobile
       ((output eDP-1 enable mode "3840x2400@60Hz"
                position "0,0" scale 2)))))
   (feature-sway-screenshot
    #:screenshot-key 'F10)
   (feature-waybar
    #:waybar-modules
    (list
     ;; rde's waybar-sway-workspaces only shows icons; show the names.
     ((@@ (rde features wm) waybar-module)
      'sway/workspaces
      `((disable-scroll . #t)
        (format . "{value}")
        (all-outputs . #f))
      `(((#{#workspaces}# button)
         ((background . none)
          (border-radius . 0.2em)
          (margin . (0.4em 0.2em))
          (padding . (0.2em 0.4em))
          (color . @base05)))
        ((#{#workspaces}# button.focused)
         ((background . @base02)
          (color . @base07)))
        ((#{#workspaces}# button.urgent)
         ((color . @base08))))
      #:placement 'modules-left)
     ;; (waybar-sway-window)
     (waybar-tray)
     (waybar-idle-inhibitor)
     (waybar-microphone)
     (waybar-volume)
     (waybar-temperature)
     (waybar-sway-language)
     (waybar-battery #:intense? #f)
     (waybar-clock))
    #:base16-css
    (let* ((commit "d2f943b1abb9c9f295e4c6760b7bdfc2125171d2")
           (name "base16-default-dark.css"))
      (origin
        (method url-fetch)
        (uri
         (string-append
          "https://raw.githubusercontent.com/mnussbaum/base16-waybar/"
          commit "/colors/" name))
        (sha256
         (base32 "1dncxqgf7zsk39bbvrlnh89lsgr2fnvq5l50xvmpnibk764bz0jb")))))
   (feature-swayidle)
   (feature-swaylock
    #:swaylock (@ (gnu packages wm) swaylock-effects)
    #:extra-config
    `((clock)
      ,#~(string-append
          "image="
          #$(origin
              (method url-fetch)
              (uri "https://pour-un-reveil-ecologique.org/media/images/fond_lock_pre.original.jpg")
              (file-name "fond_lock_pre.jpg")
              (sha256
               (base32 "1cyvaj0yvy6zvzy9yf1z6i629rwjcq3dni01phb599sp4n2cpa8g"))))))
   (feature-swaynotificationcenter)
   ;; Non WM-related features.
   (feature-backlight #:step 5)
   (feature-pipewire)
   ;; $mod+² is the scratchpad, so hold $mod+v to dictate.
   (feature-voice-typing #:trigger-key 'v)
   (feature-mpv)
   (feature-imv)
   (feature-libreoffice)))


;;; Mail
(define %mail-list
  (let ((passdir (string-append cwd "/files/pass")))
    (cons*
     "ngraves@ngraves.fr"  ; ensuring primary_email
     (delete "ngraves@ngraves.fr"
             (map (lambda file
                    (string-drop
                     (string-drop-right (car file) (string-length ".age"))
                     (+ 1 (string-length passdir))))
                  (find-files passdir "@[-a-z\\.]+\\.[a-z]{2,3}\\.age$"))))))

(define (id->type id)
  (cond
   ((string=? id "ngmx") 'gmx-fr)
   ((string=? id "ngmail") 'gmail)
   ((string=? id "nngraves") 'ovh)
   (else #f)))

(define (user->id user)
  (string-append
   (string-take user 1)
   (car (string-split (car (cdr (string-split user #\@))) #\.))))

(define* (single-mail-acc user)
  "Make a simple mail-account with ovh type by default."
  (and-let* ((id_ (user->id user))
             (type (id->type id_)))
    (mail-account
     (id (string->symbol id_))
     (fqda user)
     (type type)
     (pass-cmd (string-append "passage show " user " | head -1")))))

;; Ministry mailbox.  The RIE servers are only reachable from the ministry
;; network (the Windows hotspot, see feature-network-proxy's ministry profile),
;; over the 10.0.0.0/8 route; the login is the short user name, not the fqda.
(define %ministry-mail-provider
  `(ministry
    (smtp (host . "smtp.s2.m2.e2.rie.gouv.fr")
          (port . 25)
          (starttls? . #t))
    (imap (host . "amelie.s2.m2.e2.rie.gouv.fr")
          (folder-mapping
           . (("inbox"   . "INBOX")
              ;; isync >= 1.5 encodes names to IMAP UTF-7 itself.
              ("sent"    . "Éléments envoyés")
              ("drafts"  . "Brouillons")
              ("archive" . "Messages archivés")
              ("trash"   . "Corbeille")
              ("spam"    . "Indésirables"))))))

(define %ministry-mail-account
  (mail-account
   (id 'ministry)
   (type 'ministry)
   (fqda "nicolas.graves@developpement-durable.gouv.fr")
   (user "nicolas.graves")
   (pass-cmd
    "passage show nicolas.graves_developpement-durable.gouv.fr | head -1")))

(define* (mail-lst id fqda urls)
  "Make a simple mailing-list."
  (mailing-list
   (id   id)
   (fqda fqda)
   (config (l2md-repo
            (name (symbol->string id))
            (urls urls)))))

(define %mail-features
  (delay
    (list
     (feature-mail-settings
      #:mail-accounts
      (append (filter-map single-mail-acc %mail-list)
              (list %ministry-mail-account))
      #:mail-providers-settings
      (cons %ministry-mail-provider
            (@ (rde features mail providers) default-providers-settings))
      #:mail-directory-fn (const (string-append (getenv "XDG_STATE_HOME") "/mail"))
      #:mailing-lists (list (mail-lst 'guix-devel "guix-devel@gnu.org"
                                      '("https://yhetil.org/guix-devel/0"))
                            (mail-lst 'guix-bugs "guix-bugs@gnu.org"
                                      '("https://yhetil.org/guix-bugs/0"))
                            (mail-lst 'guix-patches "guix-patches@gnu.org"
                                      '("https://yhetil.org/guix-patches/1"))))
     (feature-msmtp)
     (feature-isync
      #:mail-account-ids
      (cons 'ministry
            (append-map
             (lambda (x) (list (string->symbol (user->id x)))) %mail-list))
      #:isync-verbose #t)
     (feature-notmuch)
     (feature-l2md)
     (feature-emacs-piem
      #:piem-inboxes `(("rde-devel"
                        :url "https://lists.sr.ht/~abcdw/rde-devel"
                        :address "~abcdw/rde-devel@lists.sr.ht"
                        :coderepo (,(string-append (getcwd) "/channels/rde/")
                                   "~/projects/src/emacs-arei/"
                                   "~/projects/src/guile-ares-rs/"))
                       ("guix-patches"
                        :url "https://yhetil.org/guix-patches/"
                        :address "guix-patches@gnu.org"
                        :coderepo ,(string-append (getcwd) "/channels/rde/")))))))


;;; SSH
(define (get-private-key)
  (find-home "~/.local/share/ssh/id_encrypt"))

;; Maybe there a better way to send the pipe into a guix shell with all three
;; packages given with (specifications->manifest)
(define* (package-get-file store package
                           #:optional file
                           #:key (output "out") (system (%current-system)))
  "Return the absolute file name of FILE within the OUTPUT directory of
PACKAGE for SYSTEM.  When FILE is omitted, return the name of the OUTPUT
directory of PACKAGE for SYSTEM.

This procedure builds upon package-file and package-output, but _does_ build
PACKAGE when it's not available in the store.  Note that this procedure calls
`package-derivation', which is costly."
  (let* ((drv (package-derivation store package system))
         (out (derivation->output-path drv output))
         (result (and file (string-append out file))))
    (unless (directory-exists? out)
      (build-derivations store (list drv)))
    (or (and (file-exists? result) result) out)))

(define (ssh-config id)
  (let* ((age
          (with-store store
            (package-get-file
             store (@ (gnu packages golang-crypto) age) "/bin/age")))
         (passage
          (with-store store
            (package-get-file
             store (@ (gnu packages password-utils) pass-age) "/bin/passage")))
         (env
          (with-store store
            (package-get-file
             store (@ (gnu packages base) coreutils-minimal) "/bin/env")))
         (port
          (open-input-pipe
           (string-append
            env " -S"
            " PASSAGE_AGE=" age
            " PASSAGE_DIR=" (string-append cwd "/files/pass")
            " PASSAGE_IDENTITIES_FILE=" (get-private-key)
            " PASSAGE_RECIPIENTS_FILE=" (get-private-key) ".pub "
            passage " show ssh/ssh_" id " 2>/dev/null")))
         (key (read-line port))
         (alist (recutils->alist port)))
    (close-pipe port)
    (ssh-host
     (host id)
     (options
      `((hostname . ,(assoc-ref alist "URI"))
        (identity-file . ,(string-append "~/.local/share/ssh/" key))
        (port . ,(and=> (assoc-ref alist "Port") string->number))
        (user . ,(assoc-ref alist "Username")))))))

;; Held by ssh-agent from ~/.local/share/ssh/id_sign.
(define %git-sign-key
  "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINd9BmbuU3HS6pbCzCe1IZGxaHHDJERXpQRZZiRkfL3a")

(define (get-ssh-feature)
  (feature-ssh
   #:ssh-agent? #t
   #:ssh-configuration
   (home-ssh-configuration
    (package (@ (gnu packages ssh) openssh-sans-x))
    (user-known-hosts-file
     (list (find-home "~/.local/share/ssh/known_hosts")))
    (toplevel-options
     '((include . "~/.cache/snakemake-guix-openstack/ssh_config")))
    (default-host "*")
    (default-options
      '((address-family . "inet"))))))

;; Like #:ssh-add-keys of feature-ssh, which runs ssh-add as soon as
;; ssh-agent is spawned, often before its socket exists: the agent then
;; stays empty.  Wait for the socket first.
(define* (feature-ssh-add-keys
          #:optional (keys (list (find-home "~/.local/share/ssh/id_sign"))))
  (feature-custom-services
   #:feature-name-prefix 'ssh-add-keys
   #:home-services
   (list
    (simple-service
     'ssh-add-keys (@ (gnu home services shepherd) home-shepherd-service-type)
     (list
      ((@ (gnu services shepherd) shepherd-service)
       (documentation "Add keys to ssh-agent once its socket exists.")
       (provision '(ssh-add-keys))
       (requirement '(ssh-agent))
       (modules '((shepherd support)))
       (one-shot? #t)
       (start
        #~(lambda _
            (let ((socket (string-append %user-runtime-dir
                                         "/ssh-agent/socket")))
              (let wait ((tries 20))
                (unless (or (file-exists? socket) (zero? tries))
                  (usleep 500000)
                  (wait (1- tries))))
              (zero? (apply system*
                            "env" (string-append "SSH_AUTH_SOCK=" socket)
                            #$(file-append (@ (gnu packages ssh)
                                              openssh-sans-x)
                                           "/bin/ssh-add")
                            "-q" '#$keys)))))))))))


;;; Emacs
;; TODO Find a way to clarify current organization with much less text, more code.
;; PARA method (https://fortelabs.com/blog/para/) with directories spheres/resources/projects/archives.
;;             with resources managed with: see ./hooks/git-biblio-prepare-commit-msg
(use-modules (rde build))

(define %org-agenda-custom-commands
  ''(("ca" "Custom: Agenda TODO [#A] items"
      ((org-ql-block '(and (todo "TODO")
                           (priority "A"))
                     ((org-ql-block-header "TODO : High-priority")))))
     ("ct" "Custom: Agenda TODO items"
      ((org-ql-block '(todo "TODO")
                     ((org-ql-block-header "TODO : All items")))))))

(define (slurp-sexps file)
  "Read FILE and return its contents as a list of S-expressions."
  (call-with-input-file file
    (lambda (port)
      (let loop ((acc '()))
        (let ((form (read port)))
          (if (eof-object? form)
              (reverse acc)
              (loop (cons form acc))))))))

(define %extra-init-el
  `(;; Use RDE style.
    (let ((rde-class (dir-locals-read-from-dir
                      ,(string-append cwd "/channels/rde"))))
      (dir-locals-set-directory-class ,cwd rde-class)
      (dir-locals-set-class-variables
       (intern ,cwd)
       '((nil
          . ((eval
              . (progn
                 (unless (boundp 'geiser-guile-load-path)
                   (defvar geiser-guile-load-path '()))
                 (make-local-variable 'geiser-guile-load-path)
                 (mapc
                  (lambda (channel)
                    (add-to-list
                     'geiser-guile-load-path
                     (concat ,(string-append cwd "/channels/") channel)))
                  (list "guix" "nonguix" "odf-dsfr" "rde"))))))))
      (dir-locals-set-directory-class ,cwd (intern ,cwd)))

    (defun format-xml ()
      "Format XML files using libxml2."
      (interactive)
      (shell-command-on-region
       1 (point-max)
       ,(file-append (@(gnu packages xml) libxml2) "/bin/xmllint --format -")
       (current-buffer) t))
    ;; clocking
    (setq org-clock-persist 'history)
    (org-clock-persistence-insinuate)
    (setq
     org-clock-persist-file
     (concat (or (getenv "XDG_CACHE_HOME") "~/.cache")
             "/emacs/org-clock-save.el"))
    ;; clocking in the task when setting a timer on a task
    (add-hook 'org-timer-set-hook 'org-clock-in)

    ;; html email and elfeed
    (setq shr-current-font "Iosevka")

    ;; help in learning keybindings
    (global-set-key (kbd "s-?") (lambda () (interactive) (embark-bindings t)))

    ;; fast smartparens toggle
    (global-set-key (kbd "s-)") 'smartparens-strict-mode)

    ;; don't save command-history, can be very big and not that useful
    (with-eval-after-load 'savehist
      (add-to-list 'savehist-ignored-variables 'command-history))

    ;; bibliography
    (setopt citar-library-file-extensions '("pdf.lz" "pdf" "docx.lz" "html"))
    ;; notes carry their citekeys in ROAM_REFS, without a dedicated tag
    (setopt citar-vulpea-references-property "ROAM_REFS"
            citar-vulpea-keyword nil)
    ;; emacs-lfs-s3-cache (growl-at) defaults to its CLI's store path.
    (when (require 'lfs-s3-cache nil t)
      (setq lfs-s3-cache-repositories '("~/resources"))
      (lfs-s3-cache-mode 1))
    (setopt citadel-resources-directory "~/resources")
    (setopt citadel-dois-file "dois.txt")
    (setopt citadel-gen-bib-file "gen.bib")

    ;; Functions we'd rather define in their own file.
    ,@(slurp-sexps (string-append cwd "/configuration.el"))))

(define %additional-elisp-packages
  (cons*
   (let ((commit "12c5845efc95950b73498fcec3b1443c66742759")
         (revision "1"))
     (package
       (name "emacs-citadel")
       (version (git-version "0.0.0" revision commit))
       (home-page "https://codeberg.org/nicolas-graves/citadel")
       (source
        (origin
          (method git-fetch)
          (uri (git-reference
                (url home-page)
                (commit commit)))
          (file-name (git-file-name name version))
          (sha256
           (base32
            "0byvy34j3zjcdivnl2qbg3mp9ig5zw1hp7fbmp5rl51vampxk98k"))))
       (build-system (@ (guix build-system emacs) emacs-build-system))
       (propagated-inputs (list emacs-parsebib))
       (synopsis "Zotero in Emacs without Zotero")
       (description synopsis)
       (license (@ (guix licenses) gpl3+))))
   ;; (let ((commit "24164db7c323488fabd72d5f725254721f309573")
   ;;       (revision "0"))
   ;;   (package
   ;;     (inherit (@(nongnu packages emacs) emacs-org-roam-ui))
   ;;     (name "emacs-org-roam-ui")
   ;;     (version (git-version "0" revision commit))
   ;;     (source
   ;;      (origin
   ;;        (method git-fetch)
   ;;        (uri (git-reference
   ;;              (url "https://github.com/org-roam/org-roam-ui")
   ;;              (commit commit)))
   ;;        (file-name (git-file-name name version))
   ;;        (sha256
   ;;         (base32
   ;;          "1jfplgmx6gxgyzlc358q94l252970kvxnig12zrim2fa27lzmpyj"))))))
   ;; (@ (nrepl-python-channel) nrepl-python)
   (strings->packages
    ;; "emacs-borg"
    "emacs-code-cells"
    "emacs-forge"
    "emacs-jsonrpc"
    "emacs-jupyter"
    ;; "emacs-magit-stgit"
    "emacs-mcp-server"
    "emacs-persid"
    ;; "emacs-parseedn"
    ;;"emacs-hl-todo"
    "emacs-claude-code-ide"
    "emacs-codex-ide"
    "emacs-consult-dir"
    "emacs-consult-org-roam"
    "emacs-restart-emacs"
    "emacs-csv-mode"
    "emacs-org-glossary"
    "emacs-org-present"
    ;; "emacs-macrostep"
    "emacs-ibrowse"
    "emacs-link-hint"
    ;; "emacs-forge"
    "emacs-emojify"
    "emacs-wgrep"
    ;; "emacs-flycheck-package"
    "emacs-consult-recoll"
    "emacs-vulpea-para"
    "emacs-vulpea-retrieve"
    "emacs-shackle"
    "emacs-agent-shell"
    "emacs-combobulate"
    "emacs-org-pomodoro")))

(define (get-emacs-features)
  (append
   (list
    (feature-emacs
     ;; The validated development snapshot now owns the conventional `server'
     ;; endpoint through home-emacs-adoption-service-type below.  Keeping this
     ;; false prevents the retired Emacs 30 daemon from competing for it.
     #:emacs-server-mode? #f
     #:default-application-launcher? #t)
    (feature
     (name 'emacs-custom)
     (home-services-getter
      (const
       (list
        (simple-service
         'emacs-extensions
         home-emacs-service-type
         (home-emacs-extension
          (init-el %extra-init-el)
          (elisp-packages %additional-elisp-packages)))))))
    (feature-emacs-message)
    (feature-emacs-appearance)
    (feature-emacs-modus-themes
     #:deuteranopia? #f)
    (feature-emacs-completion)
    (feature-emacs-corfu)
    (feature-emacs-vertico)
    (feature-emacs-pdf-tools)
    (feature-emacs-devdocs)
    (feature-emacs-dape)
    (feature-emacs-nov-el)
    (feature-emacs-comint)
    (feature-emacs-webpaste)
    (feature-emacs-help)
    (feature-emacs-all-the-icons)
    (feature-emacs-debbugs)
    (feature-emacs-flymake)
    (feature-emacs-xref)
    (feature-emacs-info)
    (feature-emacs-spelling
     #:spelling-program (@ (gnu packages hunspell) hunspell)
     #:spelling-dictionaries (strings->packages
                              "hunspell-dict-en"
                              "hunspell-dict-fr"))

    (feature-emacs-tramp)
    ;; I lost the work on emacs-dirvish...
    ;;(feature-emacs-dirvish
    ;; #:attributes '(file-size))
    (feature-emacs-eshell)
    (feature-emacs-eat)
    (feature-emacs-monocle
     #:olivetti-body-width 120)

    ;; (feature-emacs-telega)
    (feature-emacs-git)
    (feature-emacs-org
     #:org-directory (find-home "~")
     #:org-todo-keywords
     '((sequence "TODO(t)" "NEXT(n)" "|" "DONE(d!)")
       (sequence "DROP(D)" "|" "HOLD(h)")) ; waiting for someone to be ationable again
     #:org-tag-alist
     '((:startgroup)
       ;; Put mutually exclusive tags here
       (:endgroup)
       ("@home" . ?H)
       ("@freesoftware" . ?F)
       ("@work" . ?W)
       ("batch" . ?b) ; batchable task
       ("manage" . ?m) ; I'm responsible for the rythm of others
       ("organize" . ?o) ; better organization
       ("followup" . ?f))) ; someone is waiting on me to follow up

    (feature-emacs-org-agenda
     #:org-agenda-appt? #t
     #:org-agenda-custom-commands %org-agenda-custom-commands
     #:org-agenda-files
     ;; TODO This file is not guaranteed to exist, we probably should add an
     ;; activation service in RDE.
     (string-append "/home/" %user "/.cache/emacs/org-agenda-files"))
    (feature-emacs-smartparens #:show-smartparens? #t)
    (feature-emacs-eglot
     #:emacs-consult-eglot
     (@ (growl-at packages) emacs-consult-eglot-with-code-actions))
    ;; (feature-emacs-geiser)
    (feature-emacs-graphviz)
    (feature-emacs-guix)
    (feature-emacs-tempel #:default-templates? #t)

    (feature-emacs-meow)
    (feature-emacs-undo-fu-session)
    (feature-emacs-elfeed #:elfeed-org-files '("~/resources/feeds.org"))
    (feature-emacs-org-ql)
    (feature-emacs-org-agenda-files-track)
    (feature-emacs-org-dailies
     #:org-dailies-directory "~/spheres/life/journal/"
     #:org-roam-dailies? #f)
    (feature-emacs-org-roam
     #:org-roam-directory "~/resources/roam/"
     #:org-roam-capture-templates  ;resource template is provided by citar
     '(("m" "main" plain "%?"
        :if-new (file+head "main/${slug}.org" "#+title: ${title}\n")
        :immediate-finish t
        :unnarrowed t)))
    (feature-emacs-vulpea
     #:vulpea-directories (list "~/resources/roam/"))

    (feature-emacs-citation
     #:citar-library-paths (list "~/resources/files/library")
     #:citar-notes-paths (list "~/resources/roam/references")
     #:citar-default-template
     ''(:file-name "~/resources/roam/references/${citekey}.org")
     #:global-bibliography (list "~/resources/biblio.bib" "~/resources/gen.bib"))

    (feature-go)

    (feature-emacs-elisp)
    (feature-emacs-power-menu)
    (feature-emacs-shell)
    (feature-vterm)
    (feature-ghostty))
   (let* ((commit "1270f2581e47b97aa3c3b7eecfe3dc65bd24c412")
          (revision "4")
          (emacs-arei
           (package
             (inherit (@ (rde packages emacs-xyz) emacs-arei-latest))
             (name "emacs-arei")
             (version (git-version "0.9.6" revision commit))
             (source
              (origin
                (inherit (package-source emacs-arei))
                (uri (git-reference
                       (url "https://git.sr.ht/~abcdw/emacs-arei")
                       (commit commit)))
                (file-name (git-file-name name version))
                (sha256
                 (base32
                  "1xqhqibvf6d8ql3hl5l486wgy76m8z0a2ix28phbkn2jj4c79kkl")))))))
     (list (feature-guile #:guile; (@ (gnu packages guile) guile-)
                          (@ (gnu packages guile) guile-3.0-latest)
                          #:emacs-arei emacs-arei
                          #:guile-ares-rs (@ (gnu packages guile-xyz) guile-ares-rs))
           (feature-python
            #:emacs-arei-python
            ((package-input-rewriting/spec
              `(("emacs-arei" . ,(const emacs-arei))))
             emacs-arei-python))))
   (list (feature-emacs-project))))


;;; Main features
(use-modules (gnu services ssh)
             (gnu packages emacs)
             )

(define (emacs-append-text-action emacs)
  "Return a watcher callback that appends ` a' to PATH's Emacs buffer.
The buffer is deliberately left modified: its next manual save triggers the
watcher again, making the example recursive but user-paced."
  #~(lambda (path)
      (let* ((expression
              (format #f
                      "(let ((buffer (find-file-noselect ~s)))
                         (with-current-buffer buffer
                           (goto-char (point-max))
                           (insert \" a\")
                           (set-buffer-modified-p t)
                           (buffer-string)))"
                      path))
             (status
              (system* #$(file-append emacs "/bin/emacsclient")
                       "--alternate-editor=false"
                       "--eval" expression)))
        (unless (zero? status)
          (error "emacsclient append callback failed" status path)))))

;; `sudo guix system reconfigure' clones the local channel submodules as
;; root, which git refuses ("dubious ownership") unless they are listed as
;; safe directories: both the working trees and their .git/modules gitdirs.
;; Run it without -E so that root uses its own HOME, cache and git config.
(define %channel-safe-directories
  (let ((channels (string-append cwd "/channels"))
        (modules (string-append cwd "/.git/modules/channels")))
    (append-map
     (lambda (name)
       (filter file-exists?
               (list (string-append channels "/" name)
                     (string-append modules "/" name))))
     (or (scandir channels
                  (lambda (name)
                    (and (not (member name '("." "..")))
                         (file-is-directory?
                          (string-append channels "/" name)))))
         '()))))

(define (feature-root-git-safe-directories)
  (feature-custom-services
   #:feature-name-prefix 'root-git-safe-directories
   #:system-services
   (list
    (simple-service
     'root-git-safe-directories special-files-service-type
     `(("/root/.gitconfig"
        ,(plain-file
          "root-gitconfig"
          (string-append
           "[safe]\n"
           (string-concatenate
            (map (cut format #f "\tdirectory = ~a\n" <>)
                 %channel-safe-directories))))))))))

(define (feature-ministry-proxy criteria . args)
  "Reach the web through the ministry proxy on the networks matching CRITERIA,
and the ministry domains directly.  Pass ARGS to feature-network-proxy."
  (apply feature-network-proxy
         #:profiles
         `((ministry
            (match . ,criteria)
            (upstream . "confproxy.proxy.developpement-durable.gouv.fr:8080")
            (direct-domains . (".rie.gouv.fr"
                               ".din.developpement-durable.gouv.fr"
                               ".proxy.developpement-durable.gouv.fr"))
            (ssh-via-proxy . ("github.com"))))
         args))

(define (get-shell-features)
  "Zsh, as the login shell too, on every machine.  `ssh host cmd' runs the
login shell without a login: zsh then reads only .zshenv, and bash a .bashrc
that returns before anything rde adds, so the home profile has to come from
.zshenv for git, rsync or tmux to be found."
  (list
   (feature-zsh
    #:enable-zsh-autosuggestions? #t
    #:zshenv
    '("if [ -f ~/.guix-home/profile/etc/profile ]; then . ~/.guix-home/profile/etc/profile; fi"))
   (feature-bash)
   (feature
    (name 'login-shell)
    (values
     `((login-shell . ,(file-append (@ (gnu packages shells) zsh)
                                    "/bin/zsh")))))))

(define (get-base-features)
  (append
   (get-shell-features)
   (list
    (feature-codegraph)
    (feature-rtk)
    ;; GitLab token (scope api) in passage, read at each glab call.
    (feature-glab
     #:token-command (list (file-append (specification->package "pass-age")
                                        "/bin/passage")
                           "show" "gitlab/glab-token")
     #:hosts
     `(("gitlab-forge.din.developpement-durable.gouv.fr"
        ,(file-append (specification->package "pass-age") "/bin/passage")
        "show" "gitlab/din-forge-token")))
    ;; Codeberg API token in passage, read at each berg call.
    (feature-codeberg
     #:token-command (list (file-append (specification->package "pass-age")
                                        "/bin/passage")
                           "show" "codeberg/berg-token"))
    (feature-shepherd)
    (feature-shepherd-mcp)
    (feature-loopx-portfolio-observer
     #:controller
     (local-file
      "/home/graves/projects/src/shepherd-mcp/experiments/loopx-portfolio/portfolio_trial.py")
     #:config
     (local-file
      "/home/graves/projects/src/shepherd-mcp/experiments/loopx-portfolio/config-human-fourth-iteration.json")
     #:state
     "/home/graves/.local/state/shepherd-mcp/loopx-portfolio/20260828-human-iteration-4-001")
    (feature-shepherd-nrepl
     #:guile-ares-shepherd (@ (growl-at packages) guile-ares-shepherd))
    ;; Must match whatever package feature-emacs resolves to
    ;; (rde's %default-emacs-package, emacs-pgtk, since feature-emacs is
    ;; called below with no #:emacs override): emacs-mcp-server's daemon
    ;; execs bin/emacs's wrapper, which re-execs itself with a bare
    ;; basename argv[0], so Emacs falls back to a PATH search for its own
    ;; install directory and must find the same package there.
    (feature-emacs-mcp-server #:emacs emacs-pgtk)
    (feature-live-reload
     #:name 'recursive-emacs-text
     #:root (string-append cwd "/examples/emacs-hot-reload")
     #:extensions '(".txt")
     #:on-change (emacs-append-text-action emacs-pgtk)
     #:requirements '(emacs)
     #:auto-start? #f)
    (feature-emacs-guile-ares-lsp
     #:lint-checkers '("cve" "input-labels" "refresh"))
    ;; XXX: This should probably not be here but in get-desktop-services.
    ;; Since it contains basic things like elogind, I'm not sure we
    ;; can actually avoid to pass that there.
    (feature-desktop-services)
    (feature-networking
     #:mdns? #t
     ;; Split DNS for the ministry hotspot: its resolver only knows the
     ;; ministry domains, set as routing domains of ministry-hotspot-wifi (see
     ;; network-profiles-features).
     #:dns "dnsmasq")
    ;; Windows hotspot shared from a ministry laptop.
    ;; Its DHCP leases do not always carry the WPAD option, hence the
    ;; connection name.  The profile only applies while a proxy answers.
    (feature-ministry-proxy
     '((connection-id . "ministry-hotspot-wifi")
       (wpad . "confproxy.proxy.developpement-durable.gouv.fr")))
    (feature-fonts
     #:default-font-size 14
     #:extra-font-packages
     (cons* font-gnu-unifont font-liberation
            (or (and=> (or@ (odf-dsfr packages fonts) font-marianne)
                       list)
                '())))

    (feature-foot
     #:primary-paste-override? #t
     #:default-terminal? #f
     #:backup-terminal? #t)
    ;; (feature-transmission)

    (feature-compile)
    (feature-direnv)
    (feature-custom-services
     #:feature-name-prefix 'home-bin
     #:home-services
     (list
      (simple-service
          'add-local-bin-to-path
          home-environment-variables-service-type
        `(("PATH" . "$HOME/.local/bin:$PATH")))
      ;; Keep the general Recoll index used by vulpea-retrieve (mail
      ;; accounts, journal, documents) up to date; runs are incremental.
      (simple-service
          'recoll-general-index
          (@ (gnu home services mcron) home-mcron-service-type)
        (list #~(job '(next-minute-from (next-hour) '(20))
                     (lambda ()
                       (system* "recollindex" "-c"
                                (string-append
                                 (getenv "HOME")
                                 "/.local/var/lib/retrieve/recoll-general"))))))
      ;; Optional LFS document cache; activated after a verified OVH/Citar pilot.
      ;; At most five evictions; detailed log in $XDG_STATE_HOME/lfs-s3-cache/.
      (simple-service
          'lfs-s3-cache-gc
          (@ (gnu home services mcron) home-mcron-service-type)
        (list #~(job '(next-hour '(3))
                     (lambda ()
                       (system*
                        #$(file-append
                           (@ (growl-at packages lfs-s3-cache) lfs-s3-cache)
                           "/bin/lfs-s3-cache-daily")
                        (string-append (getenv "HOME") "/resources"))))))
      ;; plans/rde-emacs/04-on-demand-live-reload.md: registers
      ;; reload-file/-package/-fragment/-status/-cancel `herd' actions.
      ;; Not yet verified end to end -- see (guix-rde emacs shepherd)'s
      ;; Commentary for what to check first if `guix home reconfigure'
      ;; fails to build or `herd' can't find the service afterwards.
      (service home-emacs-development-service-type)
      (service home-emacs-adoption-service-type)
      (service home-emacs-live-controller-service-type)))
    (feature-base-packages
     #:home-packages
     (strings->packages
      "rsync" "zip"  ; documents
      "recutils" "curl" "jq" "htop" ; utils
      "btrbk" ; snapshot btrfs subvolumes
      "atool" "unzip" ; provides generic extract tool aunpack
      "python-snakemake-contracts"
      "python-snakemake-contracts-wrapper"
      "node" "codex" "bubblewrap" ; codex-related
      "tree-sitter-guix"
      ))
    ;; This helps me when both XDG_BASE_DIRS and xdg-container are
    ;; not enough.
    ((make-pam-hooks-feature 'xdg-activate-on-login)
     #:on-login
     ((@ (rde system pam-hooks) symlinks-on-login-program)
      "xdg-activate-on-login"
      '((".claude" . ".cache/claude")
        (".codex" . ".cache/codex")
        (".headroom" . ".cache/headroom")))))))

(define (get-main-features)
  (append
   (match (machine-name (%current-machine))
     ("20xwcto1ww"
      (list
       (feature-custom-services
        #:feature-name-prefix 'cups
        #:system-services
        (list (service (@ (gnu services cups) cups-service-type))))
       (feature-docker #:emacs-docker emacs-docker)
       ;; (feature-podman)

       (feature-bluetooth)
       ;; (feature-transmission)
       ;; (feature-ledger)
       (and=> (or@ (snakemake-guix features) feature-snakemake)
              (cut apply <>
                   (list
                    #:snakemake-plugins
                    (list (@ (snakemake-guix packages)
                             python-snakemake-software-deployment-plugin-guix)
                          ))))
       (feature-markdown)
       (feature-task-spooler)
       (feature-ast-grep
        #:ast-grep (@ (gnu packages rust-apps) ast-grep)
        #:tree-sitter-grammars
        (list (ast-grep-ts-grammar
               #:grammar (@ (growl-at packages) tree-sitter-guix)
               #:extensions '("scm"))))

       (feature-tex)
       ;; (feature-yt-dlp)

       (feature-qemu #:emulate-other-archs '("aarch64" "riscv64"))
       (let ((base-os (@ (gnu services virtualization) %hurd-vm-operating-system))
             (identity-file (machine-ssh-privkey-location (%current-machine))))
         (feature-custom-services
          #:feature-name-prefix 'childhurd
          #:system-services
          (list (service
                 (@ (gnu services virtualization) hurd-vm-service-type)
                 ((@ (gnu services virtualization) hurd-vm-configuration)
                  (os (operating-system
                        (inherit base-os)
                        (kernel-arguments (list "noide"))
                        (services
                         (append
                          (operating-system-user-services base-os)
                          (list
                           (simple-service 'openssh-authorize-key
                               openssh-service-type
                             `(("root"
                                ,(local-file
                                  (string-append identity-file ".pub"))))))))))
                  (type 'hurd64-qcow2)
                  (disk-size (* 20000 (expt 2 20)))
                  (memory-size (* 16 1024)))))
          #:home-services
          (list (simple-service 'childhurd-ssh home-ssh-service-type
                  (home-ssh-extension
                   (extra-config
                    (list
                     (ssh-host
                      (host "childhurd")
                      (options
                       `((hostname . "localhost")
                         (port . 10022)
                         (stricthostkeychecking . "no")
                         (identity-file . ,identity-file)))))))))))


       (feature-tmux)
       ;; (feature-ungoogled-chromium #:default-browser? #t)
       (let* ((scmiddleware  ; driver for the ministry smart card
               (primitive-load
                (string-append cwd "/files/idopte-scmiddleware.scm")))
              (firefox-policies
               (plain-file "policies.json" "\
{\"policies\": {\"SecurityDevices\": {\"Add\": {
  \"Carte agent\": \"/usr/lib/SCMiddleware/libidop11.so\"}}}}\n"))
              (firefox-container
              (xdg-container
               (name "firefox")
               (wrap-package (@ (nongnu packages mozilla) firefox))
               (run "firefox")
               (shared #~((bash-var-substitute
                           "$XDG_DATA_HOME/mozilla=$XDG_CONFIG_HOME/mozilla")
                          (bash-var-substitute
                           "$XDG_DATA_HOME/downloads=$HOME/Downloads")
                          ;; Share the HOME subvolumes, not HOME itself: a
                          ;; recursive bind of HOME, mounted after the mappings
                          ;; above, would hide them (and the mozilla profile).
                          (bash-var-substitute "$HOME/spheres")
                          (bash-var-substitute "$HOME/resources")
                          (bash-var-substitute "$HOME/projects")
                          (bash-var-substitute "$HOME/archives")))
               (exposed #~((bash-var-substitute "$HOME/.local")
                           "/dev/bus/usb" ; YubiKey
                           "/run/udev" ; FIDO device metadata and discovery
                           "/sys/class/hidraw" ; FIDO hidraw enumeration
                           "/dev/video0" ; webcam
                           "/dev/snd"   ; microphone
                           ;; Smart card: pcscd socket, driver at its
                           ;; hard-coded paths, and the driver's libraries.
                           "/run/pcscd"
                           (cons #$(file-append scmiddleware "/lib/SCMiddleware")
                                 "/usr/lib/SCMiddleware")
                           (cons #$(file-append scmiddleware "/share/SCMiddleware")
                                 "/usr/share/SCMiddleware")
                           (cons #$(file-append scmiddleware "/etc/idoss.conf")
                                 "/etc/idoss.conf")
                           (cons #$(file-append scmiddleware "/etc/idoss.lic")
                                 "/etc/idoss.lic")
                           (cons #$firefox-policies
                                 "/etc/firefox/policies/policies.json")
                           #$(gexp-input (@ (gnu packages gcc) gcc) "lib")
                           #$(@ (gnu packages security-token) pcsc-lite)))
               (preserved-env '(;; "^GTK_DATA_PREFIX$"
                                "^MOZ_ENABLE_WAYLAND$")))))
         (feature-librewolf
          #:browser (hidden-package
                     ;; (@ (nongnu packages mozilla) firefox)
                     (xdg-container->package firefox-container))))

       (feature-custom-services
        #:feature-name-prefix 'nix
        #:home-services
        (list
         (simple-service 'nix.conf home-xdg-configuration-files-service-type
           `(("nix/nix.conf"
              ,(plain-file "nix.conf"
                           "experimental-features = nix-command flakes"))))
         (simple-service 'nix-claude-wrapper home-profile-service-type
           (list
            (package
              (name "nix-claude")
              (version "1.0.0")
              (source #f)
              (build-system (@ (guix build-system trivial) trivial-build-system))
              (inputs (list (@ (gnu packages bash) bash)))
              (arguments
               (list
                #:modules '((guix build utils))
                #:builder
                #~(begin
                    (use-modules (guix build utils))
                    (let* ((claude (string-append (assoc-ref %outputs "out") "/bin/claude")))
                      (mkdir-p (dirname claude))
                      (call-with-output-file claude
                        (lambda (port)
                          (format port "#!~a~%nix run github:ryoppippi/nix-claude-code -- \"$@\"~%"
                                  (string-append (assoc-ref %build-inputs "bash") "/bin/bash"))))
                      (chmod claude #o755)))))
              (home-page "https://github.com/ryoppippi/nix-claude-code")
              (synopsis "Wrapper for nix claude")
              (description "A wrapper script that nix runs claude and forwards all arguments.")
              (license #f)))))
        #:system-services
        (list (service (@ (gnu services nix) nix-service-type))
              ))

       (feature-base-packages
        #:home-packages
        (cons*
         (@ (gnu packages version-control) git-lfs)
         (@ (gnu packages version-control) lfs-s3)
         (@ (growl-at packages lfs-s3-cache) lfs-s3-cache)
         (@ (growl-at packages lfs-s3-cache) emacs-lfs-s3-cache)
         ;; `git repro' (and the `guix submodule' extension) for channels/.
         (@ (growl-at packages guix-submodule) guix-submodule)
         ;; (@ (rde packages rust-xyz) rbw-with-ssh)
         (@ (gnu packages gnupg) pinentry-qt)
         (gexp-input (@ (gnu packages search) recoll-cli) "python")
         ;; (@ (claude-desktop-package) claude-desktop-container)
         (strings->packages
          "recoll-cli"
          "socat"
          "hicolor-icon-theme" "adwaita-icon-theme" ; themes
          "alsa-utils"  ; sound
          "wev" "wlsunset" "cage"  ; wayland
          "ccls"
          ;; "gnu-standards"  ; manual
          ;; "nerd-dictation-sox-wtype"
          ;; "task-spooler"
          ;; "texlive-beamer"
          ;; "texlive-scheme-full"
          ;; "go-github-com-mark3labs-mcp-filesystem-server"
          ;; "mumble"
          )))))
     ("2325k55"
      (append
       (list (feature-librewolf
              #:browser (@ (nongnu packages mozilla) firefox))
             (feature-custom-services
              #:feature-name-prefix 'nix
              #:system-services
              (list (service (@ (gnu services nix) nix-service-type)))))))
     (_
      (list)))
   (list

    (feature-git
     #:sign-commits? #t
     #:git-sign-key %git-sign-key
     #:git-send-email? #t)

    (feature-xdg
     #:xdg-user-directories-configuration
     (home-xdg-user-directories-configuration
      (download "~/.local/share/downloads")
      (videos "~/archives/videos")
      (music "~/archives/music")
      (pictures "~/archives/img")
      (documents "~/resources")
      (desktop "~")
      (publicshare "~")
      (templates "~"))))))


;;; Machine helpers
(define root-impermanence-btrfs-layout
  '((gnu@store  . "/gnu/store")
    (var@guix  . "/var/guix")
    (var@log  . "/var/log")
    (var@lib  . "/var/lib")
    (boot . "/boot")
    (etc@guix . "/etc/guix")     ; Necessary to sign and share store artifacts.
    (etc@NetworkManager . "/etc/NetworkManager")
    (etc@ssh . "/etc/ssh")))            ; Necessary for SSH daemon.

(define home-impermanence-para-btrfs-layout
  (append-map
   (lambda (subvol)
     (list
      (cons (string->symbol
             (if (string-prefix? "." subvol)
                 (string-drop subvol 1)
                 subvol))
            (string-append "/home/" %user "/" subvol))))
   '("projects" "spheres" "resources" "archives" ".local" ".cache")))

(define (machine-root-impermanence? machine)
  (not (assoc 'root (machine-btrfs-layout machine))))

(define (machine-home-impermanence? machine)
  (not (assoc 'home (machine-btrfs-layout machine))))

(define (get-mapped-device)
  (let ((uuid (bytevector->uuid
               (string->uuid (machine-encrypted-uuid-mapped (%current-machine))))))
    (and (uuid? uuid)
         (mapped-device
           (source uuid)
           (targets (list "enc"))
           (type luks-device-mapping)))))

(define (get-root-fs)
  (file-system
    (mount-point "/")
    (type (if (machine-root-impermanence? (%current-machine))
              "tmpfs"
              "btrfs"))
    (device (if (machine-root-impermanence? (%current-machine))
                "none"
                "/dev/mapper/enc"))
    (needed-for-boot? #t)
    (check? #f)))

(define (get-home-fs)
  (if (machine-home-impermanence? (%current-machine))
      (file-system
        (mount-point (string-append "/home/" %user))
        (type "tmpfs")
        (device "none")
        ;; User should have dir ownership.
        (options "uid=1000,gid=998,mode=0755")
        (dependencies (or (and=> (get-mapped-device) list) '())))
      (file-system
        (mount-point "/home")
        (type "btrfs")
        (device "/dev/mapper/enc")
        ;; noatime is a mount flag, not an fs option: btrfs rejects it
        ;; as data, so it goes in FLAGS.
        (flags '(no-atime))
        (options "compress=zstd,subvol=home")
        (dependencies (or (and=> (get-mapped-device) list) '())))))

(define get-btrfs-file-system
  (match-lambda
    ((subvol . mount-point)
     (file-system
       (type "btrfs")
       (device "/dev/mapper/enc")
       (mount-point mount-point)
       ;; no-atime: atime updates are metadata CoW writes that also make
       ;; snapshots diverge.  It must be a flag (MS_NOATIME), not an option
       ;; string entry, or btrfs refuses to mount.  No autodefrag: useless
       ;; write amplification on SSD with compression.
       (flags (if (string=? "/swap" mount-point) '() '(no-atime)))
       (options
        (format #f "~asubvol=~a"
                (if (string=? "/swap" mount-point)
                    "nodatacow,nodatasum,compress=no,"
                    "compress=zstd,")
                subvol))
       (needed-for-boot? (member mount-point
                                 '("/gnu/store" "/boot" "/var/guix")))
       (dependencies (append (or (and=> (get-mapped-device) list) '())
                             (if (not (machine-root-impermanence? (%current-machine)))
                                 (list (get-root-fs))
                                 '())
                             (if (and (not (machine-home-impermanence? (%current-machine)))
                                      (string-prefix? "/home/" mount-point))
                                 (list (get-home-fs))
                                 '())))))))

(define (get-swap-fs)
  (get-btrfs-file-system '(swap . "/swap")))

(define (get-btrfs-file-systems)
  (append
   (list (get-root-fs))
   (if (machine-home-impermanence? (%current-machine))
       (list (get-home-fs))
       '())
   (map get-btrfs-file-system
        (machine-btrfs-layout (%current-machine)))
   (list (file-system
           (mount-point "/boot/efi")
           (type "vfat")
           (device (machine-efi (%current-machine)))
           (needed-for-boot? #t))
         (get-swap-fs))))

(define (machine->build-machine-gexp target-machine)
  (unless (machine-guix-pubkey target-machine)
    (error (format #f "A guix public key is necessary to offload on '~a'."
                   (machine-name target-machine))))
  #~(build-machine
     (name #$(string-append (machine-name target-machine) ".local"))
     (systems (list #$(machine-architecture target-machine)))
     (user #$%user)
     (host-key #$(machine-ssh-host-key target-machine))
     (private-key #$(machine-ssh-privkey-location (%current-machine)))))

(define (machine->guix-pubkey target-machine)
  (plain-file
   (string-append (machine-name target-machine) "signing-key.pub")
   (format #f "\
(public-key
 (ecc
  (curve Ed25519)
  (q #~a#)))"
           (machine-guix-pubkey target-machine))))

(define machine->ssh-host
  (lambda (target-machine)
    (ssh-host
     (host (string-append (machine-name target-machine) ".local"))
     (options
      `((identity-file . ,(machine-ssh-privkey-location (%current-machine))))))))

;; ssh wsl, through the tunnel of feature-wsl-ssh-tunnel, which listens on
;; the loopback of %wsl-tunnel-machine.  Its host key comes from %machines,
;; under an alias that the other ports of localhost do not share.  It goes in
;; the global known hosts: Host * already sets UserKnownHostsFile, and ssh
;; keeps the first value it reads.
(define (machine->wsl-ssh-host target-machine)
  (ssh-host
   (host (machine-name target-machine))
   (options
    `((host-name . "127.0.0.1")
      (port . ,%wsl-ssh-port)
      (host-key-alias . ,(machine-name target-machine))
      (global-known-hosts-file
       . ,(plain-file "wsl-known-hosts"
                      (string-append (machine-name target-machine) " "
                                     (machine-ssh-host-key target-machine)
                                     "\n")))
      (identity-file . ,(machine-ssh-privkey-location (%current-machine)))))))

;; ssh <machine>.local with the key of the current machine.  WSL is not on
;; the network: only %wsl-tunnel-machine reaches it, as ssh wsl.
(define (feature-ssh-machines)
  (define wsl-machines
    (if (equal? (machine-name (%current-machine)) %wsl-tunnel-machine)
        (map machine->wsl-ssh-host (filter machine-wsl? %machines))
        '()))
  (feature-custom-services
   #:feature-name-prefix 'ssh-build-machines
   #:home-services
   (list
    (simple-service 'local-ssh-machines home-ssh-service-type
      (home-ssh-extension
       (extra-config (append (map machine->ssh-host
                                  (remove machine-wsl? %machines))
                             wsl-machines)))))))

(define* (get-deployable-machine target-machine-name
                                 #:key (integrate-he-in-os? #t))
  (let* ((this-machine (%current-machine))
         (target-machine
          (find (lambda (in)
                  (equal? (machine-name in) target-machine-name))
                %machines)))
    (parameterize ((%current-machine target-machine))
      ((@ (gnu machine ssh) machine)
       (operating-system (rde-config-operating-system
                          (get-config
                           #:integrate-he-in-os? integrate-he-in-os?)))
       (environment (@ (gnu machine ssh) managed-host-environment-type))
       (configuration
        (machine-ssh-configuration
          (host-name (string-append target-machine-name ".local"))
          (host-key (machine-ssh-host-key target-machine))
          (system "x86_64-linux")
          (user %user)
          (identity (machine-ssh-privkey-location this-machine))
          (allow-downgrades? #t)))))))

(define* (get-machine-features #:optional (machine (%current-machine)))
  (let* ((btrfs-file-systems (get-btrfs-file-systems))
         (user-file-systems btrfs-file-systems
                            (partition
                             (lambda (fs)
                               ;; Or: has a file-system-dependency on HOME
                               (string-prefix?
                                "/home/"
                                ;; (get-value 'home-directory config)
                                (file-system-mount-point fs)))
                             btrfs-file-systems)))
    (append
     (list
      (feature-bootloader)
      (feature-file-systems
       #:mapped-devices (list (get-mapped-device))
       #:swap-devices
       (list (swap-space (target "/swap/swapfile")
                         (dependencies (list (get-swap-fs)))))
       #:file-systems btrfs-file-systems
       #:user-pam-file-systems user-file-systems
       #:base-file-systems (list %pseudo-terminal-file-system
                                 %debug-file-system
                                 (file-system
                                   (device "tmpfs")
                                   (mount-point "/dev/shm")
                                   (type "tmpfs")
                                   (check? #f)
                                   (flags '(no-suid no-dev))
                                   (options "size=80%")  ; This line has been changed.
                                   (create-mount-point? #t))
                                 %efivars-file-system
                                 %immutable-store))
      (feature-kernel
       ;; Pinned to 7.2 (7.2.15): on 2026-12-08, 7.3.5 corrupted a page
       ;; table ("BUG: Bad page map ... pte:00000012ffffffff" right after
       ;; plugging the USB-C dock) and then panicked.  Switch back to
       ;; linux-libre / linux once a 7.3.x release fixes it.
       #:kernel
       (let ((kernel (if (null? (machine-firmware machine))
                         linux-libre-7.2
                         (@ (nongnu packages linux) linux-7.2)))
             (configs (machine-kernel-build-options machine)))
         (if (null? configs)
             kernel
             (customize-linux #:linux kernel #:configs configs)))
       #:initrd (or (or@ (nongnu system linux-initrd) microcode-initrd)
                    (@ (gnu system linux-initrd) base-initrd))
       #:initrd-modules
       (append (list "vmd") (@(gnu system linux-initrd) %base-initrd-modules))
       #:kernel-arguments  ; not clear, but these are additional to defaults
       (list "modprobe.blacklist=pcspkr" "rootfstype=tmpfs"
             ;; Compressed RAM cache in front of the Btrfs swapfile, for
             ;; big guix builds; lz4 is built in, zstd is only a module.
             "zswap.enabled=1" "zswap.compressor=lz4"
             ;; Huge pages only for programs asking for them: avoids
             ;; memory bloat and compaction stalls under build load.
             "transparent_hugepage=madvise")
       #:firmware (machine-firmware machine))
      (feature-base-services)
      (feature-more-substitutes)
      (feature-mglru)
      (feature-root-git-safe-directories))
     ;; Layout-specific features
     (if (machine-home-impermanence? machine)
         (list
          (feature-user-pam-hooks
           ;; Logs go to /var/log/pam-hooks.log; pass #:debug? #t to get
           ;; every step and backtraces there.
           #:on-login
           ((@ (rde system pam-hooks) guix-home-on-login-program))))
         (list))
     ;; Device specific features
     (if (machine-nvidia? machine)
         (list (feature-custom-services
                #:feature-name-prefix 'machine
                #:system-services
                (list (simple-service 'nvidia-mesa-utils-package
                          profile-service-type
                        (@ (gnu packages gl) mesa-utils)))))
         (list))
     (if (machine-desktop? machine)
         (append (get-desktop-features)
                 (get-emacs-features))
         (list))
     ;; Machine-specific features
     (match (machine-name machine)
       ("2325k55"
        (list (feature-host-info
               #:host-name "2325k55"
               #:timezone  "Europe/Paris"
               #:locale "fr_FR.utf8")
              (feature-ssh)
              (feature-sudoers-for-guix-deploy)))
       ("optiplex"
        (list (feature-host-info
               #:host-name "optiplex"
               #:timezone  "Europe/Paris"
               #:locale "fr_FR.utf8")
              (feature-ssh)
              (feature-sudoers-for-guix-deploy)))
       ("20xwcto1ww"
        (append
         (list (feature-host-info
                #:host-name "20xwcto1ww"
                #:timezone  "Europe/Paris"
                #:locale "en_US.utf8")
               (feature-age
                #:age (hidden-package (@ (gnu packages golang-crypto) age))
                #:age-ssh-key (find-home "~/.local/share/ssh/id_encrypt"))
               (feature-security-token)
               (feature-mount-k)
               (feature-password-store
                #:default-pass-prompt? #t
                #:default-otp-prompt? #t
                #:password-store (@ (gnu packages password-utils) pass-age)
                #:password-store-directory (string-append cwd "/files/pass")
                #:remote-password-store-url "git@git.sr.ht:~ngraves/pass")
               (get-ssh-feature)
               (feature-ssh-add-keys)
               (feature-custom-services
                #:feature-name-prefix 'build-machines
                #:system-services
                (list
                 (simple-service 'build-machines guix-service-type
                   (guix-extension
                     (build-machines
                      (map machine->build-machine-gexp
                           (filter machine-offload?
                                   (delete machine %machines)))))))))
         (network-profiles-features
          #:passage-directory (string-append cwd "/files/pass")
          #:age-identity (find-home "~/.local/share/ssh/id_encrypt"))
         (force %mail-features)))
       (_ '()))
     ;; Cross-machine features (ssh daemon + guix daemon offload)
     (list
      (feature-custom-services
       #:feature-name-prefix 'ssh-daemon-authorize-keys
       #:home-services
       (list (simple-service 'authorize-keys home-files-service-type
               `((".ssh/authorized_keys"
                  ,(plain-file "authorized-keys"
                               (string-join
                                (filter-map machine-ssh-pubkey %machines)
                                "\n"))))))
       #:system-services
       (list (service openssh-service-type
                      (openssh-configuration
                        (openssh
                         (@ (gnu packages ssh) openssh-sans-x))
                        (allow-empty-passwords? #t)
                        (password-authentication? #f)))))
      (feature-ssh-machines)
      (feature-custom-services
       #:feature-name-prefix 'build-machines-keys
       #:system-services
       (list
        (simple-service 'build-machines guix-service-type
          (guix-extension
            (authorized-keys
             (map machine->guix-pubkey
                  (filter machine-guix-pubkey %machines)))))))))))


;;; Windows Subsystem for Linux
;; The ministry Windows computer, see files/wsl/README.  It is managed by the
;; ministry: no password store or mail there.  Besides its own key, which
;; logs into the other machines, it holds id_sign and id_srht, copied by hand
;; into ~/.local/share/ssh, to sign commits and push to sourcehut.

;; The laptop logs into WSL through a tunnel that WSL opens to it, so that
;; nothing listens on the network of the ministry computer.
(define %wsl-tunnel-machine "20xwcto1ww")
(define %wsl-ssh-port 2222)

(define (get-wsl-initial-os)
  (let ((base ((@ (gnu system images wsl2) make-wsl-os) #:user %user)))
    (operating-system
      (inherit base)
      ;; WSL mounts / itself, but `guix system reconfigure' requires a root
      ;; file system.  With this type, it does not look for the device, and an
      ;; accidental `mount -a' fails instead of hiding /.
      (file-systems (list (file-system
                            (mount-point "/")
                            (device "none")
                            (type "virtiofs")
                            (check? #f))))
      ;; rde adds the account itself.
      (users (filter-map
              (lambda (account)
                (match ((@ (gnu system shadow) user-account-name) account)
                  ((? (cut string=? <> %user)) #f)
                  ("root" ((@ (gnu system shadow) user-account)
                           (inherit account)
                           (shell (wsl-root-shell))))
                  (_ account)))
              (operating-system-users base))))))

(define (wsl-root-shell)
  "Run the boot program of make-wsl-os from the user's home.  WSL starts it in
root's home, which the user Shepherd inherits but cannot enter: any command
it spawns then exits with 127.  Keep the directory of `wsl --cd'."
  (program-file
   "wsl-root-shell"
   #~(begin
       (when (string=? (getcwd) (passwd:dir (getpw 0)))
         (chdir (passwd:dir (getpw #$%user))))
       (apply execl
              #$((@ (gnu system images wsl2) wsl-boot-program) %user)
              "wsl-boot-program"
              (cdr (command-line))))))

(define (feature-wsl-base)
  "Replace feature-base-services on WSL, which has no console, udev or login
manager.  rde drops the services of the initial operating system, so declare
again those of make-wsl-os."
  (define (get-system-services config)
    (list
     (service guix-service-type
              (guix-configuration
                (http-proxy (get-value 'network-proxy config #f))))
     (service nscd-service-type)
     ;; nscd requires a system log.
     (service (@ (gnu services shepherd) shepherd-system-log-service-type))
     (service special-files-service-type
              `(("/bin/sh" ,(file-append (@ (gnu packages bash) bash)
                                         "/bin/sh"))
                ("/bin/mount" ,(file-append util-linux "/bin/mount"))
                ("/usr/bin/env" ,(file-append (@ (gnu packages base) coreutils)
                                              "/bin/env"))))
     ;; The boot program creates the user's runtime directory, not its parent.
     (simple-service 'run-user activation-service-type
       #~(begin
           (use-modules (guix build utils))
           (mkdir-p "/run/user")))
     ;; .local names of the other machines, as feature-networking #:mdns?.
     ;; Mirrored networking lets multicast through, and avahi-daemon shares
     ;; port 5353 with the mDNS responder of Windows.  Publish nothing: the
     ;; ssh and sftp-ssh services of avahi would announce an sshd that only
     ;; listens on loopback.
     (service (@ (gnu services avahi) avahi-service-type)
              ((@ (gnu services avahi) avahi-configuration)
               (publish? #f)))
     (service (@ (gnu services dbus) dbus-root-service-type))
     ;; WSL brings the network up itself, but avahi-daemon and sshd wait for
     ;; it.
     (simple-service 'wsl-networking
         (@ (gnu services shepherd) shepherd-root-service-type)
       (list ((@ (gnu services shepherd) shepherd-service)
              (documentation "Provide the network brought up by WSL.")
              (provision '(networking loopback))
              (one-shot? #t)
              (start #~(const #t)))))
     (simple-service 'wsl-conf etc-service-type
       `(;; Guix's curl has no default certificates.  /etc/environment points
         ;; at them for PAM sessions only, not for `wsl -e' or the Shepherd.
         ("gitconfig" ,(plain-file "gitconfig" "\
[http]
	sslCAInfo = /etc/ssl/certs/ca-certificates.crt
"))
         ("gai.conf" ,(local-file "files/wsl/gai.conf"))
         ("wsl.conf" ,(local-file "files/wsl/wsl.conf"))
         ("wsl-distribution.conf"
          ,(local-file "files/wsl/wsl-distribution.conf"))))))

  (feature
   (name 'wsl-base)
   (values
    `((wsl-base . #t)
      (name-service . ,(@ (gnu system nss) %mdns-host-lookup-nss))))
   (system-services-getter get-system-services)))

(define (feature-wsl-ssh-tunnel)
  "Run an ssh daemon that only accepts connections on loopback, for the key
of %wsl-tunnel-machine, and keep the same port of that machine's loopback
forwarded to it."
  (define tunnel-machine
    (find (lambda (in) (equal? (machine-name in) %wsl-tunnel-machine))
          %machines))
  (define port (number->string %wsl-ssh-port))
  (feature-custom-services
   #:feature-name-prefix 'wsl-ssh-tunnel
   #:system-services
   (list (service openssh-service-type
                  (openssh-configuration
                    (openssh (@ (gnu packages ssh) openssh-sans-x))
                    (port-number %wsl-ssh-port)
                    (password-authentication? #f)
                    (authorized-keys
                     `((,%user ,(plain-file
                                 "tunnel-machine.pub"
                                 (string-append
                                  (machine-ssh-pubkey tunnel-machine)
                                  "\n")))))
                    ;; The Shepherd listens on every address for sshd, which
                    ;; ListenAddress cannot narrow.
                    (extra-content "\
Match LocalAddress *,!127.0.0.1,!::1
  DenyUsers *
"))))
   #:home-services
   (list
    (simple-service
     'ssh-tunnel (@ (gnu home services shepherd) home-shepherd-service-type)
     (list
      ((@ (gnu services shepherd) shepherd-service)
       (documentation
        (string-append "Forward port " port " of " %wsl-tunnel-machine
                       " to the ssh daemon of WSL."))
       (provision '(ssh-tunnel))
       (start
        #~(make-forkexec-constructor
           (list #$(file-append (@ (gnu packages ssh) openssh-sans-x)
                                "/bin/ssh")
                 "-N" "-o" "BatchMode=yes" "-o" "ExitOnForwardFailure=yes"
                 "-o" "ConnectTimeout=10"
                 "-o" "ServerAliveInterval=30" "-o" "ServerAliveCountMax=3"
                 "-R" #$(string-append "127.0.0.1:" port ":127.0.0.1:" port)
                 #$(string-append %wsl-tunnel-machine ".local"))))
       (stop #~(make-kill-destructor))
       ;; Retry every 30 seconds while the machine is away, which never
       ;; reaches the limit of 5 respawns in 60 seconds.
       (respawn-delay 30)
       (respawn-limit #~'(5 . 60))))))))

(define (get-wsl-features)
  (list
   (feature-host-info
    #:host-name "wsl"
    #:timezone  "Europe/Paris"
    #:locale "en_US.utf8")
   (feature-wsl-base)
   (feature-more-substitutes)
   ;; Instead of feature-shepherd, which leaves it to the desktop session to
   ;; start the Shepherd, and feature-direnv: both also run an Emacs server.
   (feature-custom-services
    #:feature-name-prefix 'wsl-home
    #:home-services
    (list
     (service (@ (gnu home services shepherd) home-shepherd-service-type))
     (simple-service 'direnv-zsh-hook
         (@ (rde home services shells) home-zsh-service-type)
       ((@ (rde home services shells) home-zsh-extension)
        (zshrc (list "eval \"$(direnv hook zsh)\""))))))
   ;; WSL has no NetworkManager: go through the proxy whenever it answers,
   ;; that is while the VPN is on.
   (feature-ministry-proxy '((any . #t)) #:network-manager #f)
   (feature-ssh
    #:ssh-agent? #t
    #:ssh-configuration
    (home-ssh-configuration
     (package (@ (gnu packages ssh) openssh-sans-x))
     (user-known-hosts-file
      (list (find-home "~/.local/share/ssh/known_hosts")))
     (extra-config
      (list (ssh-host
             (host "git.sr.ht")
             (options
              '((identity-file . "~/.local/share/ssh/id_srht")
                (identities-only . #t))))))))
   (feature-ssh-add-keys)
   (feature-ssh-machines)
   (feature-wsl-ssh-tunnel)
   (feature-tmux)
   (feature-git #:git-sign-key %git-sign-key #:git-send-email? #f)
   ((@ (snakemake-guix features) feature-snakemake))
   (feature-xdg)
   (feature-base-packages
    #:home-packages
    (strings->packages "direnv" "postgresql" "rsync" "recutils" "curl" "jq"
                       "htop" "unzip" "zip"
                       ;; On Debian, Guix's curl and git find no certificates
                       ;; otherwise.
                       "nss-certs"
                       ;; Sets GUIX_PYTHONPATH, where Snakemake finds plugins.
                       "python")
    ;; The default, glibc-locales, takes 1 GB.
    #:base-home-packages
    (list (@ (gnu packages base) glibc-utf8-locales)))))


;;; rde-config and helpers for generating home-environment and
;;; operating-system records.

(define (get-wsl-config)
  (rde-config
   (initial-os (get-wsl-initial-os))
   (features (append %user-features (get-shell-features) (get-wsl-features)))
   (integrate-he-in-os? #t)))

(define* (get-default-config #:key (integrate-he-in-os? #f))
  (let* ((config (rde-config
                  (features (append %user-features
                                    (get-base-features)
                                    (get-main-features)
                                    (get-machine-features)))
                  (integrate-he-in-os? integrate-he-in-os?)))
         (maybe->packages (or@ (guix-submodule submodules)
                               submodules-dir->packages))
         (dev-packages (and=> maybe->packages
                              (lambda (get-package)
                                (false-if-exception
                                 (get-package "packages" #:git-fetch? #t))))))
    (if dev-packages
        (override-rde-config-with-values config dev-packages)
        config)))

(define (get-config . args)
  (if (machine-wsl? (%current-machine))
      (get-wsl-config)
      (apply get-default-config args)))

;; Dispatcher, self explanatory.
(match-let* ((((? (lambda (cmd)
                    (any (cut string-suffix? <> cmd)
                         (list "guile" "guix")))) . rest)
              (command-line))
             ((subcommand . rest) (if (null? rest) (cons '() '()) rest)))
  (match subcommand
    ('() (get-config))  ; (command-line) is guile, probably in ares.
    ("rde" (get-config))  ; See guix-rde channel.
    ("home" (rde-config-home-environment (get-config)))
    ("system"
     (match-let (((action opts ...) rest))
       (match action
         ("vm" (force my-installation-os))
         ;; On WSL, the system itself: guix system image -t wsl2.
         ("image" (if (machine-wsl? (%current-machine))
                      (rde-config-operating-system (get-config))
                      (force my-installation-os)))
         ;; sudo -E guix system CMD configuration.scm
         (_
          (or (and-let* ((nvidia (machine-nvidia? (%current-machine)))
                         (nonguix-transformation-nvidia
                          (or@ (nonguix transformations)
                               nonguix-transformation-nvidia))
                         (nvdb (or@ (nongnu packages nvidia) nvdb)))
                ((nonguix-transformation-nvidia #:driver nvdb)
                 (rde-config-operating-system (get-config))))
              (rde-config-operating-system (get-config)))))))
    ("pull" ((@ (guix-submodule channels) submodules-dir->channels)
             "channels"
             #:type '(branch . (or "origin/master" "origin/main"))))
    ("deploy"
     (list (get-deployable-machine "optiplex")
           ;; (get-deployable-machine "2325k55")
           ))
    (_        (error "This configuration is configured for \
rde, home, pull, and system subcommands only!"))))



;;; Installation

;; More info : https://guix.gnu.org/manual/en/html_node/System-Installation.html
;;             https://wiki.systemcrafters.cc/guix/nonguix-installation-guide

;; Building the installation image: `guix system image configuration.scm'

;; Sending to USB stick: `sudo dd if=/gnu/store/{sha256}-disk-image of=/dev/sdX bs=1M status=progress'

;; Boot --> shell process --> Wifi: `rfkill unblock all && nmtui'
;; If SSL cert issues, check `date`, fix with `date -s 'YYYY-MM-DD HH:mm"

;; Setup partitions : `fdisk /dev/sda' (see https://guix.gnu.org/manual/en/guix.html#Disk-Partitioning)

;; Setup encryption :
;; mkfs.vfat -F32 /dev/<EFI partition>
;; cryptsetup luksFormat --type luks2 --pbkdf pbkdf2 /dev/<root partition>
;; cryptsetup open --type luks2 /dev/<root partition> enc
;; mkfs.btrfs /dev/mapper/enc
;; mount -t btrfs /dev/mapper/enc /mnt
;; for subvol in {boot,gnu@store,var@log,var@lib,var@guix,etc@guix,etc@NetworkManager,etc@ssh,btrbk_snapshots,swap}; do\
;;   btrfs subvolume create /mnt/${subvol};\
;; done
;; EITHER
;; btrfs subvolume create /mnt/root
;; btrfs subvolume create /mnt/home
;; OR (impermanence)
;; for subvol in {spheres,projects,resources,archives,local,cache}; do\
;;   btrfs subvolume create /mnt/${subvol};\
;; done
;; umount /mnt
;; mount -o subvol=root /dev/mapper/enc /mnt OR mount -t tmpfs none /mnt
;; for subvol in {boot,gnu/store,var/guix}; do\
;;   mkdir -p /mnt/${subvol} && mount -o compress=zstd,subvol=${subvol/\//\@} /dev/mapper/enc /mnt/${subvol};\
;; done
;; mkdir -p /mnt/boot/efi
;; mount /dev/<EFI partition> /mnt/boot/efi
;; mkdir -p /mnt/swap
;; mount -o nodatacow,nodatasum,subvol=swap /dev/mapper/enc /mnt/swap
;; btrfs filesystem mkswapfile --size 4g --uuid clear /mnt/swap/swapfile
;; If it fails, see underlying commands: https://btrfs.readthedocs.io/en/latest/Swapfile.html
;; swapon /mnt/swap/swapfile

;; Setup installation environment : `herd start cow-store /mnt'

;; Pull: `guix pull && hash guix' ; default channels in /etc/guix/channels.scm

;; Find encrypted partition UUIDs for configuration: `cryptsetup luksUUID /dev/<root partition>'

;; Init installation: `guix system init configuration.scm /mnt'

;; Reboot --> `passwd' --> `passwd <username>'

;; Adapt configuration until you reach what you want.


;;; Future ideas
;; - learning panel with org-roam/org-drill
;; - proper clocking / pomodoro
;; - email workflow integration
;; - larbs: replicate dmenumount / dmenuumount functionality
;; - larbs: replicate linkhandler / menuhandler functionality
;;          embark does a lot. tweak ffap-menu, link-hint and embark-open-externally.
;; - larbs: mail notification / inbox
;; - larbs: sb-nettraf / or vnstat?
;; - age integration or sequoia.
;; - OVH email aliases.
;; - maybe switch to programmer-beop: `https://github.com/luxcem/programmer-beop'

;;; Currently abandonned:
;; - system-connection services. see commit log.

;;; Local Variables:
;;; eval: (put 'simple-service 'scheme-indent-function 2)
;;; End:

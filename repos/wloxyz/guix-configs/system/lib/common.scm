(define-module (lib common)
  #:use-module (guix gexp)
  #:use-module (gnu)
  #:use-module (gnu services base)
  #:use-module (gnu services authentication)
  #:use-module (gnu services linux)
  #:use-module (gnu services security-token)
  #:use-module (gnu services virtualization)
  #:use-module (gnu services containers)
  #:use-module (gnu services cups)
  #:use-module (gnu services desktop)
  #:use-module (gnu services dbus)
  #:use-module (gnu services sddm)
  #:use-module (gnu services networking)
  #:use-module (gnu services ssh)
  #:use-module (gnu services xorg)
  #:use-module (gnu packages admin)
  #:use-module (gnu packages android)
  #:use-module (gnu packages security-token)
  #:use-module (gnu packages firmware)
  #:use-module (gnu packages display-managers)
  #:use-module (gnu packages window-management)
  #:use-module (gnu packages linux)
  
  #:export (wlo-common-accounts
	    wlo-common-groups
	    wlo-common-packages
	    wlo-common-services
            wlo-common-issue
            wlo-common-kernel-arguments))


(define %zmk-udev-rules
  (udev-rule
   "90-zmk-devices.rules"
   (string-append "ATTRS{idVendor}==\"0011\", ATTRS{idProduct}==\"0006\", "
                  "MODE=\"0666\", ENV{ID_MM_DEVICE_IGNORE}=\"1\", "
                  "ENV{ID_MM_PORT_IGNORE}=\"1\"\n"
                  "ATTRS{idVendor}==\"0011\", ATTRS{idProduct}==\"DEAD\", "
                  "MODE=\"0666\", ENV{ID_MM_DEVICE_IGNORE}=\"1\", "
                  "ENV{ID_MM_PORT_IGNORE}=\"1\"")))

(define %tablet-udev-rules
  (udev-rule
   "70-huion-H1060P.rules"
   (string-append 
    "KERNEL==\"hidraw*\", ATTRS{idVendor}==\"256c\", ATTRS{idProduct}==\"0064\", TAG+=\"uaccess\", TAG+=\"udev-acl\"\n"
    "SUBSYSTEM==\"usb\", ATTRS{idVendor}==\"256c\", ATTRS{idProduct}==\"0064\", TAG+=\"uaccess\", TAG+=\"udev-acl\"\n"
    "SUBSYSTEM==\"input\", ATTRS{idVendor}==\"256c\", ATTRS{idProduct}==\"0064\", ENV{LIBINPUT_IGNORE_DEVICE}=\"1\"")))

(define %opentabletdriver-udev-rules
  (udev-rule
   "71-opentabletdriver.rules"
   (string-append 
    "KERNEL==\"uinput\", SUBSYSTEM==\"misc\", OPTIONS+=\"static_node=uinput\", TAG+=\"uaccess\", TAG+=\"udev-acl\"\n"
    "KERNEL==\"js[0-9]*\", SUBSYSTEM==\"input\", ATTRS{name}==\"OpenTabletDriver Virtual Tablet\", RUN+=\"/usr/bin/env rm %E{DEVNAME}\"\n"
    "SUBSYSTEM==\"input\", ATTRS{name}==\"OpenTabletDriver Virtual*\", ENV{LIBINPUT_DEVICE_GROUP}=\"OpenTabletDriver\"")))

(define %amdgpu-power-udev-rules
  (udev-rule
   "99-amdgpu-power.rules"
   (string-append
    "ACTION==\"add\", SUBSYSTEM==\"drm\", DRIVERS==\"amdgpu\", ATTR{device/power_dpm_force_performance_level}=\"high\"")))


;; a list of all of the services i use across every computer
(define wlo-common-services
  (cons* (service earlyoom-service-type)
         ;; (service plasma-desktop-service-type) ; uncomment for a full DE
         (service screen-locker-service-type
                  (screen-locker-configuration
                    (name "swaylock")
                    (program (file-append swaylock-effects "/bin/swaylock"))))

         ;; To configure OpenSSH, pass an 'openssh-configuration'
         ;; record as a second argument to 'service' below.
         (service openssh-service-type)
         (service cups-service-type)
         (service fprintd-service-type)
         
	 ;; yubikey stuff 
         (service pcscd-service-type)
         (udev-rules-service 'tablet %tablet-udev-rules)
         (udev-rules-service 'otd %opentabletdriver-udev-rules)
         (udev-rules-service 'yubikey yubikey-personalization)
	 ;; enable configuration of my keyboard
         (udev-rules-service 'qmk qmk-udev-rules)
         ;; configuration of the endgame trackball
         (udev-rules-service 'zmk %zmk-udev-rules)
         ;; allow non-root users to adjust brightness
         (udev-rules-service 'light light)
         (udev-rules-service 'android android-udev-rules)
         (udev-rules-service 'amdgpu-power %amdgpu-power-udev-rules)

         (service libvirt-service-type
                  (libvirt-configuration
                    (unix-sock-group "libvirt")
                    (listen-tcp? #t)))
         (service virtlog-service-type)
	 (service greetd-service-type
	          (greetd-configuration
	            (motd "^_^")
	            (greeter-supplementary-groups (list "video" "input" "seat"))
	            (terminals
	             (list (greetd-terminal-configuration (terminal-vt "1"))
	        	   (greetd-terminal-configuration (terminal-vt "2"))
	        	   (greetd-terminal-configuration (terminal-vt "3"))
	        	   (greetd-terminal-configuration (terminal-vt "4"))
	        	   (greetd-terminal-configuration (terminal-vt "5"))
	        	   (greetd-terminal-configuration (terminal-vt "6"))
	        	   (greetd-terminal-configuration
	        	     (terminal-vt "7")
	        	     (terminal-switch #t)
	        	     (default-session-command
                               #~(string-append #$tuigreet "/bin/tuigreet "
                                                "--time "
                                                "--cmd mango "
                                                "--power-shutdown 'loginctl poweroff' "
                                                "--power-reboot 'loginctl reboot' "
                                                "--theme 'border=magenta greet=magenta container=black prompt=white input=white action=white'")))))))
                               ;; (greetd-agreety-session
                               ;;   (command (file-append tuigreet "/bin/tuigreet"))
                               ;;   (command-args '("--issue" "--time" "--cmd" "--mango"))
                               ;;   (extra-env '(("TUIGREET_THEME_BORDER" . "magenta")
                               ;;                ("TUIGREET_THEME_GREET" . "magenta")
                               ;;                ("TUIGREET_THEME_CONTAINER" . "black")
                               ;;                ("TUIGREET_THEME_PROMPT" . "white")
                               ;;                ("TUIGREET_THEME_INPUT" . "white")
                               ;;                ("TUIGREET_THEME_ACTION" . "white")
         (service pam-limits-service-type
                  (list
                   ;; esync in wine
                   (pam-limits-entry "willow"
                                     'hard 'nofile 1048576)
                   ;; for audio work
                   (pam-limits-entry "@realtime"
                                     'both 'rtprio 99)
                   (pam-limits-entry "@realtime"
                                     'both 'memlock 'unlimited)))

         ;; https://codeberg.org/guix/guix/issues/5940
         (simple-service 'polkit-pcsc polkit-service-type (list pcsc-lite))
         (simple-service 'guix-moe guix-service-type
                         (guix-extension
                           (authorized-keys
                            (list (plain-file "guix-moe-old.pub"
                                              "(public-key (ecc (curve Ed25519) (q #374EC58F5F2EC0412431723AF2D527AD626B049D657B5633AAAEBC694F3E33F9#)))")
                                  ;; New key since 2025-10-29.
                                  (plain-file "guix-moe.pub"
                                              "(public-key (ecc (curve Ed25519) (q #552F670D5005D7EB6ACF05284A1066E52156B51D75DE3EBD3030CD046675D543#)))")))
                           (substitute-urls
                            '("https://cache-cdn.guix.moe"))))
         ;; This is the default list of services we
         ;; are appending to.
         (modify-services %desktop-services
                          (delete login-service-type)
                          (delete mingetty-service-type)
                          (delete gdm-service-type)
                          (guix-service-type
                           config => (guix-configuration
                                      (inherit config)
                                      (substitute-urls
                                       (append (list "https://nonguix-proxy.ditigal.xyz")
                                               %default-substitute-urls))
                                      (authorized-keys
                                       (append (list (local-file "./nonguix-signing-key.pub")
                                                     (local-file "./guix-hpc-signing-key.pub")
                                                     (local-file "./wlo-tower-signing-key.pub"))

                                               %default-authorized-guix-keys)))))))


(define wlo-common-packages
  (append (specifications->packages
           (list "htop"
                 "opentabletdriver" ;; from shika
                 "opentabletdriver-udev-rules" ;; ditto, but these don't seem to work. Worked around above.
                 "xwayland-satellite"
                 "niri"
                 "mangowm"
                 "swaylock-effects"
                 "light" ;; change screen brightness
                 "font-new-heterodox-mono"
                 "gvfs")) ;; not sure if necessary
          %base-packages))

(define wlo-common-groups
  (cons* (user-group (name "plugdev")) ;; for qmk/zmk firmware access
	 (user-group (name "seat"))
	 (user-group (name "realtime"))
	 (user-group (name "adbusers")) ;; enable adb
	 ;; (user-group (name "uinput")) ;; should be unnecessary
         %base-groups))

(define wlo-common-accounts
  (cons* (user-account
          (name "willow")
          (comment "Willow")
          (group "users")
          (home-directory "/home/willow")
          ;; the kvm group allows access to raw qemu
          (supplementary-groups '("wheel" "netdev" "audio" "video" "plugdev"
                                  "libvirt" "realtime" "kvm" "cgroup" "adbusers")))
	 %base-user-accounts))

(define wlo-common-issue
  "welcome home good hunter...
⠤⠤⠤⠤⠤⠤⢤⣄⣀⣀⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀ 
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠈⠉⠙⠒⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠤⠤⠶⠶⠶⠦⠤⠤⠤⠤⠤⢤⣤⣀⣀⣀⣀⣀⣀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⢀⠄⢂⣠⣭⣭⣕⠄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠤⠀⠀⠀⠤⠀⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠉⠉⠉⠉⠉⠉⠉⠉⠉
⠀⠀⢀⠜⣳⣾⡿⠛⣿⣿⣿⣦⡠⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠠⣤⣤⣤⣤⣤⣤⣤⣤⣤⣍⣀⣦⠦⠄⣀⠀⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠠⣄⣽⣿⠋⠀⡰⢿⣿⣿⣿⣿⣦⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⣼⣿⡿⠛⠛⡿⠿⣿⣿⣿⣿⣿⣿⣷⣶⣿⣁⣂⣤⡄⠀⠀⠀⠀⠀⠀
⢳⣶⣼⣿⠃⠀⢀⠧⠤⢜⣿⣿⣿⣿⣷⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢠⣾⠟⠁⠀⠀⠀⡇⠀⣀⡈⣿⣿⣿⣿⣿⣿⣿⣿⣿⣧⡀⠁⠐⠀⣀⠀⠀
⠀⠙⠻⣿⠀⠀⠀⠀⠀⠀⢹⣿⣿⡝⢿⡄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢰⡿⠋⠀⠀⠀⠀⠠⠃⠁⠀⠀⠙⢿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣶⣿⡿⠋⠀⠀
⠀⠀⠀⠙⡄⠀⠀⠀⠀⠀⢸⣿⣿⡃⢼⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⣿⣿⣿⣿⡏⠉⠉⠻⣿⡿⠋⠀⠀⠀⠀
⠀⠀⠀⠀⢰⠀⠀⠰⡒⠊⠻⠿⠋⠐⡼⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢠⣿⣿⣿⣿⠀⠀⠀⠀⣿⠇⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠸⣇⡀⠀⠑⢄⠀⠀⠀⡠⠃⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⢖⠠⠤⠤⠔⠙⠻⠿⠋⠱⡑⢄⠀⢠⠟⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠈⠉⠒⠒⠻⠶⠛⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⡄⠀⠀⠀⠀⠀⠀⠀⠀⠡⢀⡵⠃⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀ ⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⠦⣀⠀⠀⠀⠀⠀⢀⣤⡟⠉⠀⠀⠀⠀⠀⠀⠀⠀
⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀  .⠁  ⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠉⠉⠉⠉⠉⠙⠛⠓⠒⠲⠿⢍⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
                                          ...what is it you desire?")
;; unused for now
;; https://itszariep.codeberg.page/vt-colorscheme-generator/
;; https://guix.gnu.org/manual/devel/en/html_node/operating_002dsystem-Reference.html

(define wlo-common-kernel-arguments
   (cons* "vt.default_red=0x3b,0xbf,0xa3,0xeb,0x81,0xb4,0x88,0xe5,0x4c,0xbf,0xa3,0xeb,0x81,0xb4,0x8f,0xec" ;; Nord colors in tty
          "vt.default_grn=0x3b,0x61,0xbe,0xcb,0xa1,0x88,0xc0,0xe5,0x56,0x61,0xbe,0xcb,0xa1,0x88,0xbc,0xef"
          "vt.default_blu=0x3b,0x61,0x8c,0x8b,0xc1,0xe8,0xd3,0xe5,0x66,0x61,0x8c,0x8b,0xc1,0xe8,0xbb,0xf4"
          %default-kernel-arguments))

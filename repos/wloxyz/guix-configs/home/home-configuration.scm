(add-to-load-path (dirname (current-filename)))

;; This "home-environment" file can be passed to 'guix home reconfigure'
;; to reproduce the content of your profile.  This is "symbolic": it only
;; specifies package names.  To reproduce the exact same profile, you also
;; need to capture the channels being used, as returned by "guix describe".
;; See the "Replicating Guix" section in the manual.

(define-module (home-configuration))


(use-modules (gnu home)
             (guix gexp)
             (gnu packages)
             (gnu packages gnupg)
             (gnu packages mpd)
             (gnu packages shellutils)
             (gnu services)
             (gnu home services)
             (gnu home services shepherd)
             (gnu home services shells)
             (gnu home services desktop)
             (gnu home services sound)
             (gnu home services syncthing)
             (gnu home services ssh)
             (gnu home services mail)
             (gnu home services gnupg)
             (gnu home services dotfiles)
             (lib emacs))

(home-environment
 (packages (append
            ;; if there are any weird ambiguities, load them first here
            wlo-emacs-packages
            ;; Below is the list of packages that will show up in your
            ;; Home profile, under ~/.guix-home/profile.
            ;; you can provide a version number like so: "openssl@3.0.7"
            (specifications->packages
             (list
              ;; ui
              "kanshi"
              "gammastep"
              "swayidle"
              "swaylock-effects"
              "mako"
              "wdisplays"
              "libnotify"
              "waybar"
              "bibata-cursor-theme"
              "glib:bin"                ; for gsettings
              "qogir-icon-theme"
              "adwaita-icon-theme"
              "pcmanfm"  ; for anything that might need a file manager
              ;; text to speech
              "python-pocket-tts"
              "speech-dispatcher"
              ;; screensharing and other wlroots stuff
              "xdg-desktop-portal"
              "xdg-desktop-portal-wlr"
              "xdg-desktop-portal-gtk"
              
              "slurp"
              "grim"
              "flameshot"               ; for screenshots
              "wayfreeze"               ; from shika
              "satty"                   ; ditto
              "wl-clipboard"
              "rofi"
              "pinentry-rofi"
              ;; "pinentry-emacs"       ; maybe not needed, emacs-pinentry already included
              "kvantum"

              "awww"
              "mpvpaper"
              "waypaper"
              ;; essentials
              "password-store"
              ;; "librewolf"
              "icecat"
              "ublock-origin-icecat"
              "passff-icecat"
              "passff-host"
              "htop"
              "btop"
              "flatpak"
              "flatpak-xdg-utils"
              "isync"
              "tmux"
              ;; email
              "isync"
              "mu"
              "emacs-mu4e-alert"
              "emacs-message-view-patch"
              ;; "emacs-org-msg" ; 2024-09-14 uncomment when latest version is merged in guix repos
              ;; caldav
              "vdirsyncer"
              ;; social
              "mumble"
              "senpai"
              "dino"
              ;; "equibop"
              ;; gaming
              "steam"
              ;; multimedia
              "pipewire"
              "easyeffects"
              "calf"
              "lsp-plugins"
              "lsp-plugins:lv2"
              "cable"
              "mpv"
              "mpd-mpc"
              "mpdris2-rs"
              "playerctl"
              "ncmpcpp"
              "yt-dlp"
              "obs-with-cef" ;; from nonguix
              "obs-wlrobs"
              "obs-vkcapture"
              "obs-shaderfilter" 
              "gimp"
              ;; "krita"
              "blender"
              "zathura"
              "zathura-pdf-mupdf"
              "imv"
              "ffmpeg"
              "gst-libav"
              "gst-plugins-bad"
              "gst-plugins-base"
              "gst-plugins-good"
              "gst-plugins-ugly"
              
              ;; fonts
              "font-liberation"
              "font-linuxlibertine"
              "font-jigmo"              ; cjk
              "font-sarasa-gothic"      ; cjk mono, based on iosevka
              "font-gnu-freefont"       ; for every other unicode character
              "font-new-heterodox-mono" ; satisfies my sophisticated monospace desires
              "font-cormorant"          ; a nice regal-size display typeface
              "font-eb-garamond-nightly"; ditto, but for book sizes
              "font-google-noto-emoji"  ; pretty much the only option for emoji afaik
              ;; Dev tools
              "guile-next"
              "readline"
              "guile-colorized"         ; for guix interactivity
              "direnv"
              "podman"
              "fd"
              "eza"
              "foot"                    ; terminal
              "git"
              "git-lfs"
              "git:send-email"
              "zoxide"
              "ripgrep"
              "curl"
              "wget"
              "jq"
              "bat"
              "python"
              "starship"
              "elvish"                  ; from wlo-channel
              "carapace-bin"            ; ditto
              "bash-env-json"
              "carapace-bridge"
              ;; server management
              "virt-manager"
              ;; general utilities
              "aspell"
              "aspell-dict-en"
              "xdg-utils"
              "udiskie"
              "7zip"
              "rsync"
              "imagemagick"           ; needed for emacs-pdf-tools
              "bind:utils"
              ;; documentation
              "book-sicp"             ; a fun lil textbook :)
              "clhs"                  ; common lisp hyperspec, nonfree
              ;; showoff tools
              "fastfetch-minimal"
              ;; minecraft, from saayix channel.
              ;; commented because the build is long and i don't often play.
              ;; "prismlauncher"
              #|comment for easier appendage above|#))))

 ;; Below is the list of Home services.  To search for available
 ;; services, run 'guix home search KEYWORD' in a terminal.
 (services
  (list
   (simple-service 'wlo-home-env-vars-service
                   home-environment-variables-service-type
                   `(("WEBKIT_DISABLE_COMPOSITING_MODE" . "1") ; for nyxt, runelite
                     ("_JAVA_AWT_WM_NONREPARENTING" . "1")     ; for java programs under sway
                     ("EDITOR" . "emacsclient")
                     ("VISUAL" . "emacsclient")
                     ("TERMINAL" . "foot")
                     ("MOZ_PERMISSIVE_CONTENT_SANDBOX" . "1")
                     ;; make flatpak work regardless of shell
                     ("XDG_DATA_DIRS" . "${XDG_DATA_HOME}/flatpak/exports/share:${XDG_DATA_DIRS}")
                     ("XCURSOR_PATH" . "${XCURSOR_PATH}:~/.local/share/icons")))

   (service home-bash-service-type
            (home-bash-configuration
             (aliases '(("ls" . "eza --icons --color=always")
                        ("cat" . "bat")))
             (bashrc (list
                      (local-file "dot-bashrc.sh")))
             (bash-profile  (list (local-file "dot-bash_profile.sh")))))

   (service home-msmtp-service-type
            (home-msmtp-configuration
             (default-account "willow")
             (accounts
              (list
               (msmtp-account
                (name "willow")
                (configuration
                 (msmtp-configuration
                  (host "phantoma.online")
                  (port 465)
                  (user "willow@phantoma.online")
                  (password-eval "pass email/willow@phantoma.online")
                  (auth? #t)
                  (tls? #t)
                  (tls-starttls? #f))))))))

   (service home-dbus-service-type)

   (service home-pipewire-service-type)

   (service home-openssh-service-type
            (home-openssh-configuration
             (authorized-keys (list (local-file "wlo-yubikey.pub")))
             (add-keys-to-agent "yes")))

   (service home-gpg-agent-service-type
            (home-gpg-agent-configuration
             (pinentry-program
              (file-append pinentry-rofi "/bin/pinentry-rofi"))
             (ssh-support? #t)
             (extra-content "allow-loopback-pinentry\nallow-emacs-pinentry")))

   (service home-syncthing-service-type)

   (service home-dotfiles-service-type
            (home-dotfiles-configuration
             (directories '("./dotfiles"))
             (layout 'stow)))
   
   (service home-shepherd-service-type
            (home-shepherd-configuration
             (services
              (list
               (shepherd-service
                (provision '(mpd))
                (start #~(make-system-constructor (string-append #$mpd "/bin/mpd")))
                (stop #~(make-system-destructor (string-append #$mpd "/bin/mpd") "--kill"))
                (documentation "The Music Player Daemon")))))))))


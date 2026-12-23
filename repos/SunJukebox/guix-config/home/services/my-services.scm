(define-module (anon home services my-services)
  #:use-module (guix gexp)
  #:use-module (guix channels)

  #:use-module (gnu)
  #:use-module (gnu packages)

  #:use-module (gnu home)
  #:use-module (gnu home services)
  #:use-module (gnu home services desktop)
  ;; #:use-module (gnu home services dotfiles)
  #:use-module (gnu home services gnupg)
  #:use-module (gnu home services guix)
  #:use-module (gnu home services shells)
  #:use-module (gnu home services shepherd)
  #:use-module (gnu home services sound)
  #:use-module (gnu home services sway)

  #:use-module (anon packages my-packages)

  #:use-module (anon home services desktop)
  #:use-module (anon home services foot)
  #:use-module (anon home services waybar)
  #:use-module (anon home services emacs)
  #:use-module (anon home services dotemacs)

  #:export (%home-services))

(use-package-modules emacs
		     gnupg
		     linux
		     shells
		     terminals
		     window-management
		     xdisorg)

(define %home-services
  (list (simple-service 'my-env-vars-service
                        home-environment-variables-service-type
                        `(("SHELL" unquote
                           (file-append zsh "/bin/zsh"))
                          ("PATH" . "$HOME/.local/bin:$PATH")

                          ;; Guix
                          ("GUIX_PROFILE" . "$HOME/.guix-profile")

                          ;; Configure pinentry to use correct TTY
                          ;; ("GPG_TTY" . "$(tty)")

                          ;; Use XDG Specification
                          ("PASSWORD_STORE_DIR" . "$XDG_DATA_HOME/pass")

                          ;; Make sure Flatpak apps are visible
                          ("XDG_DATA_DIRS" . "$XDG_DATA_DIRS:$HOME/.local/share/flatpak/exports/share")

                          ;; Fcitx5
                          ("XMODIFIERS" . "@im=fcitx")
                          ("GTK_IM_MODULE" . "fcitx")
                          ("QT_IM_MODULE" . "fcitx")

                          ;; Wayland-specific environment variables
                          ("XDG_CURRENT_DESKTOP" . "sway")
                          ("XDG_SESSION_TYPE" . "wayland")
                          ("RTC_USE_PIPEWIRE" . "true")
                          ("SDL_VIDEODRIVER" . "wayland")
                          ("MOZ_ENABLE_WAYLAND" . "1")
                          ("CLUTTER_BACKEND" . "wayland")
                          ("ELM_ENGINE" . "wayland_egl")
                          ("ECORE_EVAS_ENGINE" . "wayland-egl")
                          ("QT_QPA_PLATFORM" . "wayland-egl")))

        ;; (service home-dotfiles-service-type (home-dotfiles-configuration
        ;; (directories (list (format #f "~a/src/my-channel/anon/files"
        ;; (getenv "HOME"))))))

        (service home-zsh-service-type
                 (home-zsh-configuration (zprofile `(,(plain-file
                                                       "zprofile-extras"
                                                       (string-append
                                                        ;; Load the Nix profile
                                                        "if [ -f /run/current-system/profile/etc/profile.d/nix.sh ]; then\n"
                                                        "  . /run/current-system/profile/etc/profile.d/nix.sh\n"
                                                        "fi\n"
                                                        "\n"))))
                                         (zshrc (list (local-file (string-append
                                                                   (getenv
                                                                    "HOME")
                                                                   "/src/dotfiles/zsh/.config/zsh/.zshrc")
								                                  "zshrc")))))

        (service home-graphical-session-service-type
                 (home-graphical-session-configuration (wayland? #t)))

	    (service home-sway-service-type
		         (sway-configuration
		          (variables `((mod . "Mod4")
			                   (term . ,(file-append foot "/bin/footclient"))
			                   (left . "h")
			                   (down . "j")
			                   (right . "l")
			                   (up . "k")
			                   (menu . ,(file-append fuzzel "/bin/fuzzel"))))
		          (inputs (list (sway-input (identifier "type:keyboard")
					                        (layout
					                         (keyboard-layout "us" "dvp")))
				                (sway-input (identifier "type:touchpad")
					                        (disable-while-typing #t)
					                        (tap #t)
					                        (extra-content '("middle_emulation enabled")))))
		          (keybindings `(;; Basics
				                 ($mod+Return . "exec $term")
				                 ($mod+Shift+c . "kill")
				                 ($mod+p . "exec $menu")
				                 ($mod+Shift+r . "reload")
				                 ($mod+Shift+e . "exec swaynag -t warning -m 'You pressed the exit shortcut. Do you really want to exit sway? This will end your Wayland session.' -B 'Yes, exit sway' 'swaymsg exit'")
				                 ;; Moving around
				                 ($mod+$left . "focus left")
				                 ($mod+$down . "focus down")
				                 ($mod+$up . "focus up")
				                 ($mod+$right . "focus right")
				                 ($mod+Shift+$left . "move left")
				                 ($mod+Shift+$down . "move down")
				                 ($mod+Shift+$up . "move up")
				                 ($mod+Shift+$right . "move right")
				                 ;; Workspace
				                 ($mod+parenleft . "workspace number 1")
				                 ($mod+parenright . "workspace number 2")
				                 ($mod+braceright . "workspace number 3")
				                 ($mod+plus . "workspace number 4")
				                 ($mod+braceleft . "workspace number 5")
				                 ($mod+bracketright . "workspace number 6")
				                 ($mod+bracketleft . "workspace number 7")
				                 ($mod+exclam . "workspace number 8")
				                 ($mod+equal . "workspace number 9")
				                 ($mod+asterisk . "workspace number 10")
				                 ($mod+Shift+parenleft . "move container to workspace number 1")
				                 ($mod+Shift+parenright . "move container to workspace number 2")
				                 ($mod+Shift+braceright . "move container to workspace number 3")
				                 ($mod+Shift+plus . "move container to workspace number 4")
				                 ($mod+Shift+braceleft . "move container to workspace number 5")
				                 ($mod+Shift+bracketright . "move container to workspace number 6")
				                 ($mod+Shift+bracketleft . "move container to workspace number 7")
				                 ($mod+Shift+exclam . "move container to workspace number 8")
				                 ($mod+Shift+equal . "move container to workspace number 9")
				                 ($mod+Shift+asterisk . "move container to workspace number 10")
				                 ;; Layout
				                 ($mod+b . "splith")
				                 ($mod+v . "splitv")
				                 ($mod+s . "layout stacking")
				                 ($mod+w . "layout tabbed")
				                 ($mod+e . "layout toggle split")
				                 ($mod+f . "fullscreen")
				                 ($mod+Shift+space . "floating toggle")
				                 ($mod+space . "focuse mode_toggle")
				                 ($mod+a . "focus parent")
				                 ;; Scratchpad
				                 ($mod+Shift+minus . "move scratchpad")
				                 ($mod+minus . "scratchpad show")
				                 ;; Volume & brightness
				                 (XF86AudioRaiseVolume ,#~(string-append "exec " #$wireplumber-minimal "/bin/wpctl set-volume @DEFAULT_SINK@ 5%+") . ("locked"))
				                 (XF86AudioLowerVolume ,#~(string-append "exec " #$wireplumber-minimal "/bin/wpctl set-volume @DEFAULT_SINK@ 5%-") . ("locked"))
				                 (XF86AudioMute ,#~(string-append "exec " #$wireplumber-minimal "/bin/wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle") . ("locked"))
				                 (XF86AudioMicMute ,#~(string-append "exec " #$wireplumber-minimal "/bin/wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle") . ("locked"))
				                 ($mod+at ,#~(string-append "exec " #$wireplumber-minimal "/bin/wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+") . ("locked"))
				                 ($mod+slash ,#~(string-append "exec " #$wireplumber-minimal "/bin/wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+") . ("locked"))

				                 (XF86MonBrightnessUp . ,#~(string-append "exec " #$brightnessctl "/bin/brightnessctl set +5%"))
				                 (XF86MonBrightnessDown . ,#~(string-append "exec " #$brightnessctl "/bin/brightnessctl set 5%-"))
				                 (Shift+XF86MonBrightnessUp . ,#~(string-append "exec " #$brightnessctl "/bin/brightnessctl set +5%"))
				                 (Shift+XF86MonBrightnessDown . ,#~(string-append "exec " #$brightnessctl "/bin/brightnessctl set +5%"))))
		          (bar (sway-bar
			            (identifier 'waybar)
			            (extra-content
			             (list
			              #~(string-append "swaybar_command " #$waybar "/bin/waybar")))))
		          (extra-content `("floating_modifier $mod normal"))))

        (service home-dbus-service-type)

        (service home-pipewire-service-type)

        (service home-foot-service-type
                 (home-foot-configuration (servers (list (home-foot-server (config-file
                                                                            (local-file
                                                                             (string-append
                                                                              (getenv
                                                                               "HOME")
                                                                              "/src/dotfiles/foot/.config/foot/foot.ini"))))))))

	    (service home-gpg-agent-service-type
                 (home-gpg-agent-configuration (pinentry-program (file-append
                                                                  pinentry-gtk2
                                                                  "/bin/pinentry-gtk-2"))
                                               (ssh-support? #t)
                                               (extra-content
                                                "enable-ssh-support")))

	    (service home-waybar-service-type
		         (home-waybar-configuration (config (local-file (string-append (getenv "HOME") "/src/dotfiles/waybar/.config/waybar/config")))))


        ;; (service home-xdg-configuration-files-service-type
        ;; `(("xdg-desktop-portal/sway-portals.conf" ,(plain-file
        ;; "sway-portals.conf" "[preferred] default=gtk
        ;; org.freedesktop.impl.portal.ScreenCast=wlr
        ;; org.freedesktop.impl.portal.Screenshot=wlr "))))

        (simple-service 'additional-channels-service
                        home-channels-service-type
                        (list (channel
                               (name 'nonguix)
                               (url "https://gitlab.com/nonguix/nonguix")
                               ;; Enable signature verification
                               (introduction
                                (make-channel-introduction
                                 "897c1a470da759236cc11798f4e0a5f7d4d59fbc"
                                 (openpgp-fingerprint
                                  "2A39 3FFF 68F4 EF7A 3D29  12AF 6F51 20A0 22FB B2D5"))))))

        (service my-emacs-service-type
                 (home-emacs-configuration
                  (inherit
                   (service-type-default-value
                    my-emacs-service-type))
                  (shepherd-requirement '(graphical-session))))

        ;; (service home-mpd-service-type
;;                  (home-mpd-configuration
;;                   (music-directory "/home/alice/Music")
;;                   (network
;;                    (home-mpd-network-configuration
;;                     (listen-address "127.0.0.1")
;;                     (port 6600)))
;;                   (extra-config "\
;; audio_output {
;;   type \"pulse\"
;;   name \"PulseAudio\"
;; }")))
        ))

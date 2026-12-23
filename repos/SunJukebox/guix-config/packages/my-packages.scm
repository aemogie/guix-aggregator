(define-module (anon packages my-packages)
  #:use-module (gnu)
  #:use-module (guix)

  #:use-module (nongnu packages editors)
  #:use-module (nongnu packages productivity)

  ;; #:use-module (anon packages texlab)

  #:export (%home-packages %system-packages))

(use-package-modules admin
                     compression
                     chromium
                     cups
                     curl
                     cryptsetup
                     ebook
                     emacs
                     emacs-xyz
                     fcitx5
                     fonts
                     freedesktop
                     glib
                     gnome
                     gnupg
                     image
                     image-viewers
                     inkscape
                     kde-graphics
                     kde-multimedia
                     linux
                     librewolf
                     node
                     package-management
                     password-utils
                     pdf
                     pulseaudio
                     python
                     python-xyz
                     qt
                     rust-apps
                     shells
                     shellutils
                     sync
                     terminals
                     tex
                     tree-sitter
                     video
                     vim
                     version-control
                     virtualization
                     vpn
                     web-browsers
                     window-management
                     xdisorg
                     xorg)

(define %browser-packages
  (list librewolf
        ungoogled-chromium
        qutebrowser))

(define %wm-packages
  (list sway
        swayidle
        swaylock
        foot
        fuzzel
        mako
        grimshot
        slurp
        waybar
        kanshi
        brightnessctl))

(define %flatpak-packages
  (list flatpak
        xdg-desktop-portal
        xdg-desktop-portal-wlr
	    xdg-desktop-portal-gtk
        xdg-utils
        flatpak-xdg-utils
        xdg-dbus-proxy
        shared-mime-info
        (list glib "bin")))

;; (define %document-prep-packages
;;   ;; (list texlive-scheme-full texlive-biber))
;;   (list tectonic-0.17.0 texlive-latexpand texlive-latexdiff))

(define %home-packages
  (append
   (list unzip
         
         ;; zsh
         zsh-autosuggestions
         zsh-completions
         zsh-syntax-highlighting

         ;; dev tools
	 stow
         node

         ;; media
         inkscape
         imv
         ffmpeg
         mpv

         ;; xwayland
         xorg-server-xwayland

         ;; password manager
         gnupg
         ;; pinentry-emacs
         password-store

         ;; font
         font-nerd-jetbrains-mono
         font-adobe-source-han-sans
         font-google-noto-emoji

         ;; books, pdf & djvu
         zathura
         zathura-djvu
         zathura-pdf-mupdf
         okular
         calibre

         ;; clipboard xclip
         wl-clipboard

         ;; sync
         rclone

         ;; sound
         pipewire
         wireplumber-minimal
         pulsemixer

         ;; appearance
         gnome-themes-extra
         adwaita-icon-theme

         ;; chinese language input
         fcitx5
         fcitx5-chinese-addons
         fcitx5-configtool
         fcitx5-gtk
         fcitx5-qt

         ;; printers & scanners
         hplip

         ;; networking
         openvpn
         network-manager-openvpn) %browser-packages %flatpak-packages))

(define %system-packages
  (append
   (list bluez
         btop
         cryptsetup
         curl
         git
         vim
         zsh)
   %base-packages))

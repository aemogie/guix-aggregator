(define-module (aetheria home services audio)
  #:use-module ((guix gexp) #:select (gexp
                                      file-append
                                      plain-file))
  #:use-module ((gnu packages mpd) #:select (mpd
                                             mpd-mpc))
  #:use-module ((gnu home services) #:select (service-type
                                               service-extension
                                               home-profile-service-type))
  #:use-module ((gnu home services shepherd) #:select (home-shepherd-service-type
                                                       shepherd-service))
  #:export (home-mpd-service-type))


(define (home-mpd-shepherd-service _)
  (list
   (shepherd-service
     (provision '(mpd))
     (start #~(make-forkexec-constructor (list #$(file-append mpd "/bin/mpd") "--no-daemon" #$(plain-file "mpd.conf" ""))))
     (stop  #~(make-kill-destructor)))))

(define home-mpd-service-type
  (service-type
    (name 'home-mpd)
    (description "Music Player Daemon")
    (extensions (list (service-extension home-shepherd-service-type home-mpd-shepherd-service)
                      (service-extension home-profile-service-type (const (list mpd-mpc)))))
    (default-value #f)))

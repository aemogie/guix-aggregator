(use-modules (gliver core types)
             (gliver contrib commands))

(define-command (media-audio-mute)
  "Mute audio."
  (exec "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))

(define-command (media-audio-volume-decrease)
  "Decrease the volume."
  (exec (string-append "wpctl set-volume @DEFAULT_AUDIO_SINK@ "
                       (number->string media-volume-delta) "%-")))

(define-command (media-audio-volume-increase)
  "Increase the volume."
  (exec (string-append "wpctl set-volume @DEFAULT_AUDIO_SINK@ "
                       (number->string media-volume-delta) "%+")))

(define-command (media-mic-mute)
  "Mute audio."
  (exec "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"))

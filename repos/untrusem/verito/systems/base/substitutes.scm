(define-module (systems base substitutes)
  #:use-module (gnu))

(define-public %substitutes-keys
  (cons*
   (plain-file "guix-moe-old.pub"
     "(public-key (ecc (curve Ed25519) (q #374EC58F5F2EC0412431723AF2D527AD626B049D657B5633AAAEBC694F3E33F9#)))")
   (plain-file "guix-moe.pub"
     "(public-key (ecc (curve Ed25519) (q #552F670D5005D7EB6ACF05284A1066E52156B51D75DE3EBD3030CD046675D543#)))")
   %default-authorized-guix-keys))

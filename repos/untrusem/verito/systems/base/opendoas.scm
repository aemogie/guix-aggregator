(define-module (systems base opendoas)
  #:use-module (radix services admin)
  #:use-module (radix utils)
  #:export (general
            power-management))

(define general
  (list
    (permit
      (identity ":wheel")
      (setenv `(("GUILE_LOAD_PATH" . #t)
                ("SSL_CERT_FILE" . #t)
                ("SSL_CERT_DIR" . #t))))))

(define power-management
  (map (lambda (cmd)
         (permit (identity ":wheel")
                 (nopass? #t)
                 (command cmd)
                 (args '())))
       `("zzz")))

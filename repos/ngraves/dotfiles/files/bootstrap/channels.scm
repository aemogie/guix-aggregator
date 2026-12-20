;; Install `guix submodule' where it is missing, such as on a new Debian WSL.
;; From the top of this repository, with the submodules of channels/ checked
;; out:
;;
;;   guix pull -C files/bootstrap/channels.scm --disable-authentication
;;   hash -r
;;   guix submodule pull --disable-authentication
;;
;; Both pulls use the checked out commits.

(use-modules (guix channels)
             (ice-9 popen)
             (ice-9 rdelim))

;; The top of the repository, two directories above this one.
(define root
  (dirname (dirname (dirname (canonicalize-path (current-filename))))))

(define (submodule->channel name)
  (let* ((directory (string-append root "/channels/" (symbol->string name)))
         (port (open-pipe* OPEN_READ "git" "-C" directory "rev-parse" "HEAD"))
         (commit (read-line port)))
    (unless (and (zero? (status:exit-val (close-pipe port)))
                 (string? commit))
      (error "submodule not checked out:" directory))
    (channel
      (name name)
      (url directory)
      (branch "master")
      (commit commit))))

(map submodule->channel '(guix guix-submodule))

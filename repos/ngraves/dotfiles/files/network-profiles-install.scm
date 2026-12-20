;;; network-profiles-install: root half of network-profiles-sync.
;;;
;;; Run through a NOPASSWD sudo rule, so it trusts nothing from its caller
;;; but a staging directory: STAGING/nm/NAME.nmconnection files are installed
;;; as %nm-directory/managed-NAME.nmconnection, STAGING/iwd/FILE as
;;; %iwd-directory/FILE.  Usage: network-profiles-install [--force] STAGING
;;;
;;; The hash of every installed file is kept in %state-file, so that:
;;; - a profile edited in place (nmcli, nm-applet) is left alone with a
;;;   warning instead of being overwritten, unless --force is given;
;;; - a profile gone from the staging directory is removed, if unedited.
;;; Files that were never installed by this script are never touched.
;;;
;;; The program loading this file defines first %nm-directory,
;;; %iwd-directory, %state-file, %nmcli and %sha256sum.

(use-modules (ice-9 ftw)
             (ice-9 match)
             (ice-9 popen)
             (ice-9 rdelim)
             (ice-9 regex)
             (ice-9 textual-ports)
             (srfi srfi-1)
             (srfi srfi-26))

(define %max-size (* 64 1024))
(define %errors 0)

(define (say level fmt . args)
  (format #t "~a: ~a~%" level (apply format #f fmt args))
  (force-output))

(define (fail fmt . args)
  (apply say "error" fmt args)
  (exit 1))

(define (error! fmt . args)
  (set! %errors (+ 1 %errors))
  (apply say "error" fmt args))

;;; Arguments and caller.

(define-values (%force? %staging)
  (match (cdr (command-line))
    (("--force" staging) (values #t staging))
    ((staging) (values #f staging))
    (_ (fail "usage: network-profiles-install [--force] STAGING"))))

(define %caller
  (or (and=> (getenv "SUDO_UID") string->number)
      (fail "run through sudo")))

(define (check-private-directory directory)
  "Make sure DIRECTORY is a real directory of the caller, closed to others."
  (let ((st (false-if-exception (lstat directory))))
    (unless (and st
                 (eq? 'directory (stat:type st))
                 (= %caller (stat:uid st))
                 (zero? (logand #o077 (stat:perms st))))
      (fail "~a is not a private directory of uid ~a" directory %caller))))

;;; Files.

(define (read-regular-file file)
  "Return the content of FILE, a regular file which is not a symlink, or #f
if FILE doesn't exist.  Throw if it is something else or too big."
  (let ((port (catch 'system-error
                (lambda () (open file (logior O_RDONLY O_NOFOLLOW)))
                (lambda args
                  (if (= ENOENT (system-error-errno args))
                      #f
                      (apply throw args))))))
    (and port
         (let ((st (stat port)))
           (unless (eq? 'regular (stat:type st))
             (close-port port)
             (error "not a regular file" file))
           (when (> (stat:size st) %max-size)
             (close-port port)
             (error "file too big" file))
           (let ((content (get-string-all port)))
             (close-port port)
             content)))))

(define (file-hash file)
  (and (file-exists? file)
       (let* ((port (open-pipe* OPEN_READ %sha256sum "--" file))
              (line (read-line port)))
         (close-pipe port)
         (and (string? line)
              (car (string-split line #\space))))))

(define (write-private-file file content)
  "Atomically replace FILE with CONTENT, readable by root only."
  (let ((tmp (string-append file ".network-profiles-tmp")))
    (when (false-if-exception (lstat tmp))
      (delete-file tmp))
    (let ((port (open tmp (logior O_WRONLY O_CREAT O_EXCL O_NOFOLLOW) #o600)))
      (put-string port content)
      (close-port port))
    (chown tmp 0 0)
    (chmod tmp #o600)
    (rename-file tmp file)))

;;; State: lines of "HASH DESTINATION".

(define (read-state)
  (if (file-exists? %state-file)
      (filter-map (lambda (line)
                    (match (string-index line #\space)
                      (#f #f)
                      (i (cons (substring line (+ i 1))
                               (substring line 0 i)))))
                  (string-split (call-with-input-file %state-file
                                  get-string-all)
                                #\newline))
      '()))

(define (write-state state)
  (let ((directory (dirname %state-file)))
    (unless (file-exists? directory)
      (mkdir directory #o700)))
  (write-private-file
   %state-file
   (string-concatenate
    (map (match-lambda ((dest . hash) (string-append hash " " dest "\n")))
         (sort state (lambda (a b) (string<? (car a) (car b))))))))

;;; Profiles.

(define %nm-name-rx (make-regexp "^[a-z0-9][a-z0-9.-]*\\.nmconnection$"))
(define %iwd-name-rx
  (make-regexp "^[A-Za-z0-9_=-][A-Za-z0-9 _.=@-]*\\.(8021x|psk|open)$"))

(define (staged-profiles kind name-rx destination)
  "Return (DESTINATION . CONTENT) pairs for the files of the KIND
subdirectory of the staging directory."
  (let ((directory (string-append %staging "/" kind)))
    (if (not (file-exists? directory))
        '()
        (begin
          (check-private-directory directory)
          (filter-map
           (lambda (name)
             (cond
              ((member name '("." "..")) #f)
              ((not (regexp-exec name-rx name))
               (error! "ignoring ~a/~a: bad file name" kind name)
               #f)
              (else
               (catch #t
                 (lambda ()
                   (cons (destination name)
                         (read-regular-file
                          (string-append directory "/" name))))
                 (lambda (key . args)
                   (error! "ignoring ~a/~a: ~a ~s" kind name key args)
                   #f)))))
           (or (scandir directory) '()))))))

(define (settings content)
  "Return the \"[section] key=value\" lines of CONTENT, an INI file."
  (let loop ((lines (string-split content #\newline))
             (section "")
             (result '()))
    (match lines
      (() (reverse result))
      ((line . rest)
       (let ((line (string-trim-both line)))
         (cond
          ((string-prefix? "[" line) (loop rest line result))
          ((or (string-null? line) (string-prefix? "#" line))
           (loop rest section result))
          (else (loop rest section
                      (cons (string-append section " " line) result)))))))))

(define (changed-keys old new)
  "Return the \"[section] key\" settings differing between OLD and NEW,
without their values, which may be secrets."
  (delete-duplicates
   (map (lambda (setting)
          (match (string-index setting #\=)
            (#f (string-trim setting))
            (i (string-trim (substring setting 0 i)))))
        (lset-xor string=? (settings old) (settings new)))))

(define (main)
  (check-private-directory %staging)
  (let* ((profiles
          (append
           (staged-profiles "nm" %nm-name-rx
                            (cut string-append %nm-directory "/managed-" <>))
           (staged-profiles "iwd" %iwd-name-rx
                            (cut string-append %iwd-directory "/" <>))))
         (%staging-errors %errors)
         (state (read-state))
         (nm-changed? #f))

    (define (record! dest)
      (set! state (acons dest (file-hash dest) (alist-delete dest state))))

    (define (install! dest content what)
      (let ((directory (dirname dest)))
        (unless (file-exists? directory)
          (mkdir directory #o700)))
      (write-private-file dest content)
      (record! dest)
      (when (string-prefix? %nm-directory dest)
        (set! nm-changed? #t))
      (say "info" "~a ~a" what dest))

    (define (edited? dest)
      (let ((recorded (assoc-ref state dest)))
        (not (and recorded (equal? recorded (file-hash dest))))))

    ;; Install or update.
    (for-each
     (match-lambda
       ((dest . content)
        (catch #t
          (lambda ()
            (let ((current (read-regular-file dest)))
              (cond
               ((not current)
                (install! dest content "installed"))
               ((string=? current content)
                (unless (assoc-ref state dest)
                  (say "info" "adopted ~a, already up to date" dest))
                (record! dest))
               ((or %force? (not (edited? dest)))
                (install! dest content
                          (if (edited? dest) "overwrote local edits of"
                              "updated")))
               (else
                (say "warning"
                     "~a was edited locally (~a), left alone; run \
network-profiles-sync --force to overwrite it"
                     dest
                     (string-join (changed-keys content current) ", "))))))
          (lambda (key . args)
            (error! "~a: ~a ~s" dest key args)))))
     profiles)

    ;; Remove what is no longer staged, unless some staged file was rejected:
    ;; its profile would be taken for one gone from passage.
    (for-each
     (match-lambda
       ((dest . hash)
        (unless (or (assoc dest profiles) (positive? %staging-errors))
          (cond
           ((not (false-if-exception (lstat dest)))
            (set! state (alist-delete dest state)))
           ((or %force? (not (edited? dest)))
            (delete-file dest)
            (set! state (alist-delete dest state))
            (when (string-prefix? %nm-directory dest)
              (set! nm-changed? #t))
            (say "info" "removed ~a" dest))
           (else
            (say "warning" "~a is gone from passage but was edited locally, \
left alone; run network-profiles-sync --force to remove it" dest))))))
     state)

    (write-state state)

    (when nm-changed?
      (let ((status (system* %nmcli "connection" "reload")))
        (unless (zero? status)
          (say "warning" "nmcli connection reload failed (status ~a); \
is NetworkManager running?" status))))

    (exit (if (zero? %errors) 0 1))))

(umask #o077)
(main)

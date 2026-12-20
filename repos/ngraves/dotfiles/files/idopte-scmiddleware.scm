;; SPDX-License-Identifier: GPL-3.0-or-later
;; Idopte SCMiddleware: PKCS#11 driver for French agent cards ("IN Generic
;; contact", IN Groupe ChipDoc).  Unfree; this is ChamberSign's build, as ANTS
;; only publishes the Windows one.  Evaluates to the package, so that it can
;; be built with: guix build -f files/idopte-scmiddleware.scm
;;
;; The binaries hard-code /usr/lib/SCMiddleware, /usr/share/SCMiddleware and
;; /etc/idoss.{conf,lic}: map those in the container that uses the driver.

(use-modules (guix packages) (guix download) (guix gexp)
             (guix build-system copy)
             (gnu packages debian) (gnu packages elf)
             (gnu packages gcc) (gnu packages security-token))

(package
  (name "idopte-scmiddleware")
  (version "6.23.44.0")
  (source
   (origin
     (method url-fetch)
     (uri (string-append
           "https://support.chambersign.fr/" version
           "-scmiddleware-user_idopte_" version "_ubun22_amd64.deb"))
     (file-name (string-append name "-" version ".deb"))
     (sha256 (base32 "1i9cxh8ilv9y94k5dyw1s5gpdb7p2vw7p4pvkfdnx4r536j5aspy"))))
  (build-system copy-build-system)
  (arguments
   (list
    #:strip-binaries? #f
    #:validate-runpath? #f
    #:install-plan
    #~'(("usr/lib/SCMiddleware" "lib/")
        ("usr/share/SCMiddleware" "share/")
        ("etc/idoss.conf" "etc/")
        ("etc/idoss.lic" "etc/"))
    #:phases
    #~(modify-phases %standard-phases
        (replace 'unpack
          (lambda* (#:key source #:allow-other-keys)
            (invoke "dpkg-deb" "-x" source ".")))
        (add-after 'unpack 'patch-binaries
          (lambda* (#:key inputs #:allow-other-keys)
            (let* ((ld.so (search-input-file
                           inputs "/lib/ld-linux-x86-64.so.2"))
                   (rpath (string-join
                          (list "/usr/lib/SCMiddleware"
                                #$(file-append pcsc-lite "/lib")
                                #$(file-append (gexp-input gcc "lib") "/lib")
                                (dirname ld.so))
                          ":")))
              (for-each
               (lambda (file)
                 (chmod file #o755)
                 (invoke "patchelf" "--set-rpath" rpath file))
               (cons "usr/lib/SCMiddleware/idocachesrv"
                     (find-files "usr/lib/SCMiddleware" "\\.so")))
              ;; The module spawns this daemon, and hangs if it cannot run.
              (invoke "patchelf" "--set-interpreter"
                      ld.so
                      "usr/lib/SCMiddleware/idocachesrv"))))
        (add-after 'patch-binaries 'wrap-daemon
          ;; The module spawns this daemon with unusable standard descriptors:
          ;; its socket then lands on one that it closes when daemonizing, and
          ;; it spins forever.  It also wants a directory for its PID file.
          (lambda _
            (with-directory-excursion "usr/lib/SCMiddleware"
              (rename-file "idocachesrv" "idocachesrv-real")
              (call-with-output-file "launcher.c"
                (lambda (port)
                  (display "
#include <fcntl.h>
#include <sys/stat.h>
#include <unistd.h>
int main (int argc, char **argv)
{
  for (int fd = 0; fd < 1024; fd++)
    close (fd);
  open (\"/dev/null\", O_RDWR);	/* 0 */
  dup (0);			/* 1 */
  dup (0);			/* 2 */
  mkdir (\"/var\", 0755);
  mkdir (\"/var/run\", 0755);
  execv (\"/usr/lib/SCMiddleware/idocachesrv-real\", argv);
  return 127;
}
" port)))
              (invoke "gcc" "-O2" "-w" "-o" "idocachesrv" "launcher.c")
              (delete-file "launcher.c")))))))
  (native-inputs (list dpkg patchelf-0.16))
  (inputs (list pcsc-lite `(,gcc "lib")))
  (supported-systems '("x86_64-linux"))
  (home-page "https://www.idopte.com")
  (synopsis "PKCS#11 driver for smart cards")
  (description "Proprietary smart card middleware, with a PKCS#11 module.")
  (license #f))

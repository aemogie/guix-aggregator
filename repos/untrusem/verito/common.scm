;; SPDX-FileCopyrightText: 2025 Untrusem <mysticmoksh@riseup.net>
;; SPDX-License-Identifier: GPL-3.0-or-later


(define-module (common)
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-26)
  #:use-module (ice-9 match)
  #:use-module (ice-9 popen)
  #:use-module (ice-9 textual-ports)
  #:use-module (guix diagnostics)
  #:use-module (guix i18n)
  #:use-module (guix store)
  #:use-module (guix gexp)
  #:use-module (nonguix transformations)
  ;; #:use-module (rosenthal)
  #:use-module (sops secrets)

  #:declarative? #f

  ;; #:export (get-sops-secret)
  #:export (verito-plain)
  #:export (verito-blobs))

(define verito-path
  (getcwd))

(define (verito-plain . name)
  (let ((plain (in-vicinity verito-path "files/plain")))
    (match name
      (()
       (local-file plain #:recursive? #t))
      ((file)
       (or (search-path (list plain) file)
           (leave (G_ "file '~a' not found.~%") file))))))

(define (verito-blobs . name)
  (let ((blobs (in-vicinity verito-path "files/blobs")))
    (match name
      (()
       (local-file blobs #:recursive? #t))
      ((file)
       (or (search-path (list blobs) file)
           (leave (G_ "file '~a' not found.~%") file))))))

;; SPDX-FileCopyrightText: 2025 Untrusem <mysticmoksh@riseup.net>
;; SPDX-License-Identifier: GPL-3.0-or-later


(define-module (home untrusem packages)
  #:use-module (guix channels)
#:use-module (guix inferior)
#:use-module (gnu )
#:use-module (guix gexp)
    #:use-module (guix packages)
  #:use-module (guix git-download)
  #:use-module (guix licenses)
  #:use-module (srfi srfi-1))

;; for my temporary packages

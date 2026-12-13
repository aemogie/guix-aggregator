;; SPDX-FileCopyrightText: 2025 Untrusem <mysticmoksh@riseup.net>
;; SPDX-License-Identifier: GPL-3.0-or-later

;; (use-modules (guix ci))

(cons*
       (channel
        (name 'rain-and-roses)
        (url "https://codeberg.org/untrusem/Rain-and-Roses")
        (branch "trunk"))
       (channel
        (name 'guix)
        (url "https://git.guix.gnu.org/guix.git")
        (branch "master")
        (introduction
         (make-channel-introduction
          "9edb3f66fd807b096b48283debdcddccfea34bad"
          (openpgp-fingerprint
           "BBB0 2DDF 2CEA F6A8 0D1D  E643 A2A0 6DF2 A33A 54FA"))))
       (channel
        (name 'nonguix)
        (url "https://gitlab.com/nonguix/nonguix")
        (branch "master")
        (introduction
         (make-channel-introduction
          "897c1a470da759236cc11798f4e0a5f7d4d59fbc"
          (openpgp-fingerprint
           "2A39 3FFF 68F4 EF7A 3D29  12AF 6F51 20A0 22FB B2D5"))))
       (channel
        (name 'small-guix)
        (url "https://codeberg.org/fishinthecalculator/small-guix")
	(branch "main")
        (introduction
         (make-channel-introduction
          "f260da13666cd41ae3202270784e61e062a3999c"
          (openpgp-fingerprint
           "8D10 60B9 6BB8 292E 829B  7249 AED4 1CC1 93B7 01E2"))))
       (channel
        (name 'radix)
        (url "https://codeberg.org/anemofilia/radix.git")
        (branch "main")
        (introduction
         (make-channel-introduction
          "f9130e11e35d2c147c6764ef85542dc58dc09c4f"
          (openpgp-fingerprint
           "F164 709E 5FC7 B32B AEC7  9F37 1F2E 76AC E3F5 31C8"))))
       (channel
        (name 'rosenthal)
        (url "https://codeberg.org/hako/rosenthal.git")
        (branch "trunk")
        (introduction
         (make-channel-introduction
          "7677db76330121a901604dfbad19077893865f35"
          (openpgp-fingerprint
           "13E7 6CD6 E649 C28C 3385  4DF5 5E5A A665 6149 17F7"))))
       ;; (channel
       ;;   (name 'guix-android)
       ;;   (url "https://framagit.org/tyreunom/guix-android.git")
       ;;   (branch "master")
       ;;   (introduction
       ;;    (make-channel-introduction
       ;;     "d031d039b1e5473b030fa0f272f693b469d0ac0e"
       ;;     (openpgp-fingerprint
       ;;      "1EFB 0909 1F17 D28C CBF9  B13A 53D4 57B2 D636 EE82"))))
       %default-channels)

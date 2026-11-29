(cons* (channel
        (name 'nonguix)
        (url "https://gitlab.com/nonguix/nonguix")
        ;; Enable signature verification:
        (introduction
         (make-channel-introduction
          "897c1a470da759236cc11798f4e0a5f7d4d59fbc"
          (openpgp-fingerprint
           "2A39 3FFF 68F4 EF7A 3D29  12AF 6F51 20A0 22FB B2D5"))))

       (channel
        (name 'saayix)
        (branch "entropy")
        (url "https://codeberg.org/look/saayix")
        (introduction
         (make-channel-introduction
          "12540f593092e9a177eb8a974a57bb4892327752"
          (openpgp-fingerprint
           "3FFA 7335 973E 0A49 47FC  0A8C 38D5 96BE 07D3 34AB"))))       

       (channel
        (name 'wlo)
        (url "https://codeberg.org/wloxyz/wlo-guix")
        (branch "main")
        (introduction
         (make-channel-introduction
          "5c11e7464681cc1f606bdfe294db33df6ae5eb3b"
          (openpgp-fingerprint
           "EFF0 6641 4E41 405C 5444 98D9 7768 34F4 223A E8E3"))))
       
       (channel
        (name 'shikanox)
        (url "https://codeberg.org/ch4og/shikanox.git")
        (branch "main")
        (commit "78a65cac2462c1901964fb48b427ebb3f5e3012f")
        (introduction
         (make-channel-introduction
          "fe3b5f72aa676c69f4d43507bdd18fb051906917"
          (openpgp-fingerprint
           "7C9E 7EBA 828C 58DF DACE  5BED 4DCC 7AB7 FC75 319B"))))

       (channel
         (name 'nebula)
         (url "https://codeberg.org/apoorv569/nebula")
         (branch "master")
         ;; Enable signature verification:
         (introduction
          (make-channel-introduction
           "2f1be757b40f78456220823b71aace5277c5f33d"
           (openpgp-fingerprint
            "53B4 8418 D76A 3EF1 1BCC  92A8 4FDB 05CF 5D67 6283"))))
       
       %default-channels)

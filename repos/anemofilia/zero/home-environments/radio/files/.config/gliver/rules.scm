(use-modules
 (gliver contrib layout manual)
 (gliver contrib commands workspace))

;; Workspaces ______________________________________________________________________
(unless (> (length (output-workspaces (output-current))) 1)
  (set! *workspace-name-default* "1")
  (workspace-rename *workspace-name-default*)
  (for-each (compose workspace-create number->string) (iota 7 2))
  (workspace-focus-by-name *workspace-name-default*))

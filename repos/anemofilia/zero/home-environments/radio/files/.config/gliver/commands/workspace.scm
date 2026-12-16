(use-modules (gliver core)
             (gliver core types)
             (gliver core window)
             (gliver contrib commands)
             (gliver contrib commands window)
             (gliver contrib commands workspace))

(define-command (workspace-focus-1)
  "Focus on workspace number 1."
  (workspace-focus-by-name "1"))

(define-command (workspace-focus-2)
  "Focus on workspace number 2."
  (workspace-focus-by-name "2"))

(define-command (workspace-focus-3)
  "Focus on workspace number 3."
  (workspace-focus-by-name "3"))

(define-command (workspace-focus-4)
  "Focus on workspace number 4."
  (workspace-focus-by-name "4"))

(define-command (workspace-focus-5)
  "Focus on workspace number 5."
  (workspace-focus-by-name "5"))

(define-command (workspace-focus-6)
  "Focus on workspace number 6."
  (workspace-focus-by-name "6"))

(define-command (workspace-focus-7)
  "Focus on workspace number 7."
  (workspace-focus-by-name "7"))

(define-command (window-workspace-move name)
  #:interactive (string)
  "Move the current window to workspace NAME."
  (let ((win (window-current))
        (target (and name (workspace-find-by-name name))))
    (cond
     ((not win) (log-debug "No current window."))
     ((not target) (log-debug "Workspace not found: ~a" name))
     (else
      (window-move-to-workspace! win target #:focus #f) ;; should be focus?
      (log-debug "Moved window ~a to ~a." win name)))))

(define-command (window-workspace-move-1)
  "Move window to workspace number 1."
  (window-workspace-move "1"))

(define-command (window-workspace-move-2)
  "Move window to workspace number 2."
  (window-workspace-move "2"))

(define-command (window-workspace-move-3)
  "Move window to workspace number 3."
  (window-workspace-move "3"))

(define-command (window-workspace-move-4)
  "Move window to workspace number 4."
  (window-workspace-move "4"))

(define-command (window-workspace-move-5)
  "Move window to workspace number 5."
  (window-workspace-move "5"))

(define-command (window-workspace-move-6)
  "Move window to workspace number 6."
  (window-workspace-move "6"))

(define-command (window-workspace-move-7)
  "Move window to workspace number 7."
  (window-workspace-move "7"))

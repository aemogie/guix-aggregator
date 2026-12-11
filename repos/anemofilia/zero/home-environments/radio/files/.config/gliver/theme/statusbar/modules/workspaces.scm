;;; gliver/contrib/ui/gleui/statusbar/modules/workspaces.scm --- Workspaces statusbar module
;;;
;;; Copyright (C) 2026 Gliver Contributors
;;; SPDX-License-Identifier: GPL-3.0-or-later

(use-modules
  (cairo)
  (ice-9 format)
  (srfi srfi-1)
  (gliver core)
  (gliver contrib ui gleui widgets)
  (gliver contrib ui gleui widgets flex)
  (gliver contrib ui gleui widgets stack)
  (gliver contrib ui gleui statusbar state)
  (gliver deps color))

(define (%workspace-status workspace current-workspace)
  "Returns workspace status: active, urgent, and/or occupied."
  (define urgent? (any (lambda (w) (and (window? w) (window-urgent? w)))
                       (workspace-windows workspace)))
  (define active? (and current-workspace (eq? workspace current-workspace)))
  (define occupied? (not (null? (workspace-windows workspace))))
  `(,@(if active? '(active) '())
    ,@(if urgent? '(urgent) '())
    ,@(if occupied? '(occupied) '())))

(define* (make-module-workspaces #:key
                                 status->colors
                                 (id 'workspaces)
                                 (section 'left)
                                 (custom-labels '())  ;; alist to overwrite labels
                                 (hooks (list *workspace-switch-hook*
                                              *workspace-created-hook*
                                              *workspace-destroy-hook*))
                                 (indicator-height 2)
                                 (format-name #f)
                                 (padding-x 5)
                                 (padding-y 4))
  "Create a workspaces module."

  (define (%workspace-label workspace)
    "Returns the workspace label, may have icon associated."
    (let* ((id (workspace-id workspace))
           (raw-name (workspace-name workspace))
           (formatted (and (procedure? format-name)
                           (catch #t
                             (lambda () (format-name workspace))
                             (lambda (k . args)
                               (log-warn "Statusbar: workspaces format-name failed for workspace ~a: ~a ~a"
                                         id k args)
                               #f))))
           (name (if (string? formatted)
                     formatted
                     raw-name))
           ;; check if custom label is provided
           (custom-label (assoc-ref custom-labels name)))
      (or custom-label name (format #f "~a" id))))

  (define (%update module output)
    "Update active workspace text and state on module."
    (let* ((ws (if output
                   (or (output-workspace-current output)
                       (workspace-current))
                   (workspace-current))))
      (if (and ws (workspace? ws))
          (let ((label (%workspace-label ws)))
            (statusbar-module-text-set! module (or label ""))
            (statusbar-module-state-set! module ws)
            (statusbar-module-tooltip-set! module (workspace-name ws))
            (statusbar-module-visible?-set! module #t))
          (begin
            (statusbar-module-text-set! module "")
            (statusbar-module-state-set! module #f)
            (statusbar-module-visible?-set! module #f)))))

  (define (%get-workspaces output)
    "Returns the list of available workspaces."
    (if output (output-workspaces output) '()))

  (define* (%make-workspace-indicator bg #:key width height)
    (define* (workspace-indicator-widget module output #:key #:allow-other-keys)
      (gleui-w-custom
       (lambda (cr avail-h avail-w)
         (values width height))

       (lambda (cr x y width height push-hit!)
         (define (%set-color! hex)
           (let ((rgba (and hex (parse-hex-color-rgba hex))))
             (when rgba (apply cairo-set-source-rgba cr rgba))
             #t))

         (cairo-save cr)
         (when (%set-color! bg)
           (cairo-rectangle cr x y width height)
           (cairo-fill cr))
         (cairo-restore cr)
         #f)))

    (make-statusbar-module
      #:id 'workspace-indicator
      #:name "workspace-indicator"
      #:interval #f
      #:bg-color bg
      #:padding-x 0
      #:padding-y 0
      #:widget-fn workspace-indicator-widget))

  (define (%pill-widget module output workspace current-workspace font font-size bar-height)
    "Build a clickable gleui pill widget for WORKSPACE."
    (let* ((lbl    (%workspace-label workspace))
           (status (%workspace-status workspace current-workspace)))
      (call-with-values (lambda () (status->colors status))
        (lambda (bg fg top)
          (gleui-w-clickable
           (gleui-w-column
            (list (gleui-w-box #f
                   #:bg-color top
                   #:min-height indicator-height
                   #:min-width (+ 1 font-size padding-x)
                   #:padding-top indicator-height)
                  (gleui-w-box
                   (gleui-w-text lbl
                                 #:font font
                                 #:font-size font-size
                                 #:color fg
                                 #:markup? #f
                                 #:multiline? #f)
                   #:max-height (- bar-height indicator-height)
                   #:padding-x padding-x
                   #:padding-y padding-y
                   #:radius 0
                   #:bg-color bg
                   #:inset-border? #f
                   #:align 'center)))
           #:data workspace
           #:on-click (lambda (button x y target)
                        (%on-click button x y module output target))
           #:on-scroll (lambda (axis delta _target)
                         (%on-scroll axis delta module output)))))))

  (define* (%workspace-widget module output
                              #:key
                              (bar-height #f)
                              (font *statusbar-font*)
                              (font-size *statusbar-font-size*)
                              #:allow-other-keys)
    "Build declarative gleui row widget displaying all workspaces on OUTPUT."
    (let ((workspaces (%get-workspaces output)))
      (and (pair? workspaces)
           (let ((current-workspace (or (output-workspace-current output)
                                        (workspace-current))))
             (gleui-w-row
              (map (lambda (ws)
                     (%pill-widget module output ws current-workspace font font-size bar-height))
                   workspaces)
              #:cross-align 'center)))))

  (define (%on-click button x y module output workspace)
    "Switch to workspace on left click."
    (when (and (= button 272) (workspace? workspace))
      (let ((target (or workspace
                        (and output (output-workspace-current output))
                        (workspace-current))))
        (when (and target (workspace? target))
          (log-info "Statusbar: switching to workspace ~a" (workspace-name target))
          (workspace-focus! target)))))

  (define (%on-scroll axis delta module output)
    "Cycle workspaces on scroll wheel"
    ;; : delta < 0 is scroll up, delta > 0 is scroll down.
    (let ((current (if output
                       (or (output-workspace-current output) (workspace-current))
                       (workspace-current))))
      (when current
        (let ((target (if (< delta 0)
                          (workspace-prev current)
                          (workspace-next current))))
          (when target
            (workspace-focus! target))))))

  (make-statusbar-module
   #:id id
   #:name "Workspaces"
   #:section section
   #:interval #f  ;; event-driven via hooks
   #:hooks hooks
   #:bg-color "#1A1A1A"
   #:fg-color "#A1A1A1"
   #:border-color 0
   #:border-width 0
   #:border-radius 0
   #:padding-x padding-x
   #:padding-y padding-y
   #:widget-fn %workspace-widget
   #:on-click %on-click
   #:on-scroll %on-scroll))

; (statusbar-register-module! 'workspaces make-module-workspaces)

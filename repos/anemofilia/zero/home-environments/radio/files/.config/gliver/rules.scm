(use-modules
 (ice-9 threads)
 (gliver core container)
 (gliver core hooks)
 (gliver core helpers)
 (gliver core types)
 (gliver core workspace)
 (gliver contrib commands)
 (gliver contrib commands workspace)
 (gliver contrib layout manual)
 (srfi srfi-1))

;; Hooks for updating *container-block-tree* _______________________________________
(define-var *container-block-tree* '())

(define (on-container-created workspace)
  (let ((workspace (container-workspace container)))
    (assoc-set! *container-block-tree* workspace container)))

(define (on-container-split container new-container)
  (define (tree-replace tree x y)
    (if (eqv? tree x) y
      (map (lambda (tree) (tree-replace tree x y)) tree)))
  (let ((workspace (container-workspace container)))
    (assoc-set! *container-block-tree*
                workspace
                (tree-replace (assoc-ref *container-block-tree* workspace)
                              container
                              (list container new-container)))))

(define (on-container-destroy container workspace)
  (define (tree-delete tree x)
    (cond ((not (list? tree)) tree)
          ((member x tree) (car (delete x tree)))
          (else (map (lambda (tree) (tree-delete tree x)) tree))))
  (let ((workspace (container-workspace container)))
    (assoc-set! *container-block-tree*
                workspace
                (tree-delete (assoc-ref *container-block-tree* workspace)
                             container))))

(define (on-workspace-created workspace)
  (assoc-set! *container-block-tree*
              workspace
              (car (workspace-containers workspace))))

(define (on-workspace-destroy workspace)
  (assoc-remove! *container-block-tree* workspace))

(gliver-hook-add! *container-created-hook* 'on-container-created)
(gliver-hook-add! *container-split-hook*   'on-container-split)
(gliver-hook-add! *container-destroy-hook* 'on-container-destroy)
(gliver-hook-add! *workspace-created-hook* 'on-workspace-created)
(gliver-hook-add! *workspace-destroy-hook* 'on-workspace-destroy)

;; Auxiliar procedures for working with container blocks ___________________________
(define (container-block-height container-block)
  (cond ((container? container-block)
         (container-height container-block))
        ((container-block-vertically-split?)
         (container-block-height (car container-block)))
        ((container-block-horizontally-split?)
         (+ (container-block-height (car container-block))
            *container-inner-gap*
            (container-block-height (cadr container-block))))))

(define (container-block-width container-block)
  (cond ((container? container-block)
         (container-width container-block))
        ((container-block-horizontally-split?)
         (container-block-width (car container-block)))
        ((container-block-vertically-split?)
         (+ (container-block-width (car container-block))
            *container-inner-gap*
            (container-block-width (cadr container-block))))))

(define (container-block-vertically-split? container-block)
  (and (list? container-block)
       (apply = (map container-block-height container-block))))

(define (container-block-horizontally-split? container-block)
  (and (list? container-block)
       (apply = (map container-block-width container-block))))

(define (container-block-workspace container-block)
  (let loop ((xs container-block))
    (let ((container (find container? xs)))
      (if container
        (container-workspace container)
        (loop (apply append container-block))))))

;; 8 is taken here because it is a power of two and its not too big nor too small
(define *container-size-delta* 8)

(define* (container-block-resize-towards-margin!
          container-block
          #:optional (delta *container-size-delta*)
          #:key (margin 'top)
                (animate #t))

  (define* (container-resize-towards-margin!
           container
           #:optional (delta *container-size-delta*)
           #:key (margin 'top)
                 (animate #t))
    (let ((width (container-width container))
          (height (container-height container))
          (x (container-x container))
          (y (container-y container)))
      (case margin
        ((top)
         (container-size-set! container width (+ height delta))
         (container-position-set! container x (- y delta)))
        ((bottom)
         (container-size-set! container width (+ height delta)))
        ((left)
         (container-size-set! container (+ width delta) height)
         (container-position-set! container (- x delta) y))
        ((right)
         (container-size-set! container (+ width delta) height)))))

  (cond ((container? container-block)
         (container-resize-towards-margin!
          container-block delta
          #:margin margin #:animate animate))
        ((even? delta)
         (parallel
          (container-block-resize-towards-margin!
           (car container-block) (/ delta 2)
           #:margin margin #:animate animate)
          (container-block-resize-towards-margin!
           (cadr container-block) (/ delta 2)
           #:margin margin #:animate animate)))
        ((odd? delta)
         (parallel
          (container-block-resize-towards-margin!
           (car container-block) (/ (1+ delta) 2)
           #:margin margin #:animate animate)
          (container-block-resize-towards-margin!
           (cadr container-block) (/ (1- delta) 2)
           #:margin margin #:animate animate)))))

(define (container-container-block-complement container)
  (call-with-current-continuation
   (lambda (return)
     (let loop ((container-block
                 (assoc-ref *container-block-tree*
                            (container-block-workspace container))))
       (cond ((= container-block container) #f)
             ((equal? (car container-block) container)
              (return (cadr container-block)))
             ((equal? (cadr container-block) container)
              (return (car container-block)))
             (else (parallel
                    (loop (car container-block))
                    (loop (cadr container-block)))))))))

(define (container-resize-towards-margin delta margin)
  (parallel
   (container-block-resize-towards-margin!
     (container-current)
     delta
     #:margin margin
     #:animate #f)
   (container-block-resize-towards-margin!
     (container-container-block-complement (container-current))
     (- delta)
     #:margin margin
     #:animate #f)))

; (define-command (container-grow-towards-left-margin)
;   (container-resize-towards-margin *container-size-delta* 'left))
; (define-command (container-grow-towards-bottom-margin)
;   (container-resize-towards-margin *container-size-delta* 'bottom))
; (define-command (container-grow-towards-top-margin)
;   (container-resize-towards-margin *container-size-delta* 'top))
; (define-command (container-grow-towards-right-margin)
;   (container-resize-towards-margin *container-size-delta* 'right))

; (define-command (container-shrink-towards-left-margin)
;  (container-resize-towards-margin (- *container-size-delta*) 'left))
; (define-command (container-shrink-towards-bottom-margin)
;   (container-resize-towards-margin (- *container-size-delta*) 'bottom))
; (define-command (container-shrink-towards-top-margin)
;   (container-resize-towards-margin (- *container-size-delta*) 'top))
; (define-command (container-shrink-towards-right-margin)
;   (container-resize-towards-margin (- *container-size-delta*) 'right))

;; Workspaces ______________________________________________________________________
(set! *workspace-name-default* "1")
(workspace-rename *workspace-name-default*)
(for-each (compose workspace-create number->string) (iota 7 2))
(workspace-focus-by-name *workspace-name-default*)

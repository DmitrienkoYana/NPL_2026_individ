;; A one-pile take-away game with memoized recursive evaluation.
;; Every entry is a pair: (winning? . winning-first-move).

(define (positive-moves? moves)
  (if (null? moves)
      #t
      (and (integer? (car moves))
           (> (car moves) 0)
           (positive-moves? (cdr moves)))))

(define (distinct-moves? moves)
  (or (null? moves)
      (and (not (member (car moves) (cdr moves)))
           (distinct-moves? (cdr moves)))))

(define (validate-game max-stones moves)
  (if (not (and (integer? max-stones)
                (>= max-stones 0)
                (<= max-stones 2000)))
      (error "N must be an integer between 0 and 2000"))
  (if (or (not (list? moves))
          (null? moves)
          (not (positive-moves? moves))
          (not (distinct-moves? moves)))
      (error "Moves must be distinct positive integers")))

(define (analyze-positions max-stones moves)
  (validate-game max-stones moves)
  (let ((memo (make-vector (+ max-stones 1) 'unknown))
        (computed 0))

    ;; Resolve the outcome for a position recursively; cache it once.
    (define (resolve stones)
      (let ((cached (vector-ref memo stones)))
        (if (not (eq? cached 'unknown))
            cached
            (let ((answer (try-moves stones moves)))
              (vector-set! memo stones answer)
              (set! computed (+ computed 1))
              answer))))

    ;; A winning position has a legal move to a losing position.
    (define (try-moves stones remaining)
      (if (null? remaining)
          (cons #f #f)
          (let ((move (car remaining)))
            (if (and (<= move stones)
                     (not (car (resolve (- stones move)))))
                (cons #t move)
                (try-moves stones (cdr remaining))))))

    ;; Force all states from 0 to N so the full table is available.
    (let fill ((stones 0))
      (if (<= stones max-stones)
          (begin (resolve stones)
                 (fill (+ stones 1)))
          (cons memo computed)))))

(define (winning-position? table stones)
  (car (vector-ref table stones)))

(define (best-first-move table stones)
  (cdr (vector-ref table stones)))

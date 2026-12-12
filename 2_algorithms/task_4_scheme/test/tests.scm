(load "../src/Game.scm")

(define passed 0)
(define total 0)

(define (check label ok)
  (set! total (+ total 1))
  (if ok
      (begin
        (set! passed (+ passed 1))
        (display "OK: ")
        (display label)
        (newline))
      (begin
        (display "FAIL: ")
        (display label)
        (newline)
        (exit 1))))

(define (raises-error? thunk)
  (catch #t
    (lambda () (thunk) #f)
    (lambda (key . args) #t)))

(define (entry table n)
  (vector-ref table n))

(define a (analyze-positions 20 '(1 3 4)))
(define table (car a))
(define only-one (car (analyze-positions 12 '(1))))
(define moves-two (car (analyze-positions 12 '(2))))

(check "позиция 0 проигрышная" (not (winning-position? table 0)))
(check "таблица содержит 21 позицию" (= (vector-length table) 21))
(check "позиция 1 выигрышная" (winning-position? table 1))
(check "из 1 убираем 1" (= (best-first-move table 1) 1))
(check "позиция 2 проигрышная" (not (winning-position? table 2)))
(check "позиция 3 выигрышная" (winning-position? table 3))
(check "позиция 4 выигрышная" (winning-position? table 4))
(check "из 4 можно убрать 4" (= (best-first-move table 4) 4))
(check "из 5 выгодно убрать 3" (= (best-first-move table 5) 3))
(check "позиция 7 проигрышная" (not (winning-position? table 7)))
(check "позиция 9 проигрышная" (not (winning-position? table 9)))
(check "позиция 14 проигрышная" (not (winning-position? table 14)))
(check "из 15 можно убрать 1" (= (best-first-move table 15) 1))
(check "ход 1: чётная позиция проигрышна" (not (winning-position? only-one 6)))
(check "ход 1: нечётная позиция выигрышна" (winning-position? only-one 7))
(check "ход 2: позиции 0 и 1 проигрышные"
       (and (not (winning-position? moves-two 0))
            (not (winning-position? moves-two 1))))
(check "ход 2: позиция 2 выигрышная" (winning-position? moves-two 2))
(check "ход 2: позиция 4 проигрышная" (not (winning-position? moves-two 4)))
(check "мемоизация: каждое состояние вычислено один раз" (= (cdr a) 21))
(check "каждый указанный выигрышный ход ведёт в проигрыш"
       (let loop ((n 0))
         (if (= n 21) #t
             (let ((win (winning-position? table n)))
               (and (if win
                        (let ((move (best-first-move table n)))
                          (and (member move '(1 3 4))
                               (<= move n)
                               (not (winning-position? table (- n move)))))
                        #t)
                    (loop (+ n 1)))))))
(check "проигрышная позиция не имеет хода в проигрыш"
       (let loop ((n 0))
         (if (= n 21) #t
             (and (if (winning-position? table n)
                      #t
                      (let scan ((moves '(1 3 4)))
                        (or (null? moves)
                            (and (or (> (car moves) n)
                                     (winning-position? table (- n (car moves))))
                                 (scan (cdr moves))))))
                  (loop (+ n 1))))))
(check "ходы больше N допустимы, все позиции проигрышные"
       (let ((b (car (analyze-positions 4 '(5 6)))))
         (let loop ((n 0))
           (or (= n 5)
               (and (not (winning-position? b n)) (loop (+ n 1)))))))
(check "отрицательное N запрещено"
       (raises-error? (lambda () (analyze-positions -1 '(1 3)))))
(check "пустой набор ходов запрещён"
       (raises-error? (lambda () (analyze-positions 10 '()))))
(check "нулевой ход запрещён"
       (raises-error? (lambda () (analyze-positions 10 '(0 1)))))
(check "отрицательный ход запрещён"
       (raises-error? (lambda () (analyze-positions 10 '(-2 1)))))
(check "повторяющийся ход запрещён"
       (raises-error? (lambda () (analyze-positions 10 '(1 1 3)))))
(check "дробный ход запрещён"
       (raises-error? (lambda () (analyze-positions 10 '(1 2.5)))))
(check "слишком большое N запрещено"
       (raises-error? (lambda () (analyze-positions 2001 '(1 3)))))

(display "ИТОГО: ")
(display passed)
(display " из ")
(display total)
(display " тестов пройдено")
(newline)

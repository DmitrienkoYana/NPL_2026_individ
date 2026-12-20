(ns grid.tests
  (:require [clojure.test :refer :all]
            [grid.core :as g]))

(deftest grid-parsing
  (is (= ["...." ".#.." "...."] (g/parse-grid ["...." ".#.." "...."])))
  (is (thrown? Exception (g/parse-grid [])))
  (is (thrown? Exception (g/parse-grid ["..." ".."])))
  (is (thrown? Exception (g/parse-grid ["..." ".X."]))))

(deftest search-first-free-rectangle
  (is (= [0 0] (g/find-spot ["...." "...."] 2 1)))
  (is (= [2 0] (g/find-spot ["##.." ".#.."] 2 1)))
  (is (= [2 0] (g/find-spot ["##.." ".#.."] 2 2)))
  (is (nil? (g/find-spot ["####"] 1 1)))
  (is (nil? (g/find-spot ["...."] 5 1)))
  (is (nil? (g/find-spot ["...."] 0 1))))

(deftest reserve-rectangle
  (let [a (atom ["...." "...."])]
    (is (= [0 0] (g/place! a 2 2)))
    (is (= ["##.." "##.."] @a))
    (is (= [2 0] (g/place! a 2 2)))
    (is (= ["####" "####"] @a))
    (is (nil? (g/place! a 1 1)))))

(deftest commands
  (let [a (atom ["..." "..."])]
    (is (= "GRID 3 2\n...\n...\nEND\n" (g/command a "SHOW")))
    (is (= "ERR invalid_size\n" (g/command a "PLACE 0 2")))
    (is (= "ERR invalid_size\n" (g/command a "PLACE a 2")))
    (is (= "ERR unknown_command\n" (g/command a "HELLO")))
    (is (= "PLACED 0 0\n" (g/command a "PLACE 3 2")))
    (is (= "NO_SPACE\n" (g/command a "PLACE 1 1")))))

(deftest concurrent-placement
  (let [a (atom [".........."])
        futures (doall (repeatedly 10 #(future (g/place! a 1 1))))
        coords (mapv deref futures)]
    (is (= 10 (count (set coords))))
    (is (= ["##########"] @a))
    (is (nil? (g/place! a 1 1)))))

(defn -main [& _]
  (let [results (run-tests 'grid.tests)]
    (when (pos? (+ (:fail results) (:error results)))
      (System/exit 1))))

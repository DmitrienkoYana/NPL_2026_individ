(ns grid.core
  (:require [clojure.string :as str]))

(defn parse-grid [lines]
  (let [rows (vec (remove str/blank? (map str/trim lines)))
        width (count (first rows))]
    (when (or (empty? rows) (zero? width)
              (> width 100) (> (count rows) 100)
              (not-every? #(= (count %) width) rows)
              (not-every? #(re-matches #"[.#]+" %) rows))
      (throw (ex-info "Invalid grid: expected a rectangular set of . and #, up to 100x100" {})))
    rows))

(defn load-grid [filename]
  (parse-grid (str/split-lines (slurp filename))))

(defn free-at? [rows x y w h]
  (every? (fn [[xx yy]] (= \. (nth (nth rows yy) xx)))
          (for [yy (range y (+ y h))
                xx (range x (+ x w))] [xx yy])))

(defn find-spot [rows w h]
  (let [width (count (first rows))
        height (count rows)]
    (when (and (integer? w) (integer? h) (pos? w) (pos? h)
               (<= w width) (<= h height))
      (first (for [y (range (inc (- height h)))
                   x (range (inc (- width w)))
                   :when (free-at? rows x y w h)] [x y])))))

(defn fill-rect [rows x y w h]
  (reduce (fn [acc yy]
            (assoc acc yy
                   (apply str (map-indexed (fn [xx c]
                                              (if (and (<= x xx) (< xx (+ x w))) \# c))
                                            (nth acc yy)))))
          rows (range y (+ y h))))

(defn place! [grid-atom w h]
  ;; CAS ensures concurrent requests never reserve overlapping cells.
  (loop []
    (let [before @grid-atom
          coord (find-spot before w h)]
      (if-not coord
        nil
        (let [[x y] coord
              after (fill-rect before x y w h)]
          (if (compare-and-set! grid-atom before after)
            coord
            (recur)))))))

(defn command [grid-atom line]
  (let [parts (str/split (str/trim line) #"\s+")]
    (cond
      (= parts ["SHOW"]) (str "GRID " (count (first @grid-atom)) " " (count @grid-atom) "\n"
                               (str/join "\n" @grid-atom) "\nEND\n")
      (and (= 3 (count parts)) (= "PLACE" (first parts)))
      (let [w (try (Long/parseLong (second parts)) (catch NumberFormatException _ nil))
            h (try (Long/parseLong (nth parts 2)) (catch NumberFormatException _ nil))]
        (if (and w h (pos? w) (pos? h) (<= w 100) (<= h 100))
          (if-let [[x y] (place! grid-atom w h)]
            (str "PLACED " x " " y "\n")
            "NO_SPACE\n")
          "ERR invalid_size\n"))
      :else "ERR unknown_command\n")))

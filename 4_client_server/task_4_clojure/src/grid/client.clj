(ns grid.client
  (:require [clojure.string :as str])
  (:import (java.net Socket)
           (java.io BufferedReader InputStreamReader OutputStreamWriter BufferedWriter)))

(defn -main [& args]
  (if (< (count args) 3)
    (do (println "Usage: clojure -M -m grid.client HOST PORT SHOW|PLACE W H") (System/exit 2))
    (try
      (let [[host port & cmd] args]
        (with-open [socket (Socket. host (Integer/parseInt port))
                    reader (BufferedReader. (InputStreamReader. (.getInputStream socket) "UTF-8"))
                    writer (BufferedWriter. (OutputStreamWriter. (.getOutputStream socket) "UTF-8"))]
          (.write writer (str (str/join " " cmd) "\n"))
          (.flush writer)
          (when-let [first-line (.readLine reader)]
            (println first-line)
            (when (str/starts-with? first-line "GRID ")
              (loop []
                (let [line (.readLine reader)]
                  (when line
                    (println line)
                    (when (not= "END" line) (recur)))))))))
      (catch Exception e
        (binding [*out* *err*] (println "ERROR:" (.getMessage e)))
        (System/exit 1)))))

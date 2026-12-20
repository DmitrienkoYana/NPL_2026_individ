(ns grid.server
  (:require [grid.core :as g])
  (:import (java.net ServerSocket Socket)
           (java.io BufferedReader InputStreamReader OutputStreamWriter BufferedWriter)))

(defn handle-client [^Socket socket state]
  (with-open [s socket
              reader (BufferedReader. (InputStreamReader. (.getInputStream s) "UTF-8"))
              writer (BufferedWriter. (OutputStreamWriter. (.getOutputStream s) "UTF-8"))]
    (loop []
      (when-let [line (.readLine reader)]
        (.write writer (g/command state line))
        (.flush writer)
        (recur)))))

(defn -main [& args]
  (if (not= (count args) 2)
    (do (binding [*out* *err*] (println "Usage: clojure -M -m grid.server PORT GRID.txt")) (System/exit 2))
    (try
      (let [[p filename] args
            port (Long/parseLong p)
            _ (when (or (< port 1) (> port 65535)) (throw (Exception. "Invalid port")))
            grid (atom (g/load-grid filename))]
        (with-open [server (ServerSocket. (int port))]
          (println "Clojure grid TCP server on port" port)
          (while true
            (let [client (.accept server)]
              (future
                (try (handle-client client grid)
                     (catch Exception e (binding [*out* *err*] (println "Client error:" (.getMessage e))))))))))
      (catch Exception e
        (binding [*out* *err*] (println "ERROR:" (.getMessage e)))
        (System/exit 1)))))

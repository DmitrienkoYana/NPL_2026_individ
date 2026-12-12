module Main (main) where

import Koch (Point (..), kochVertices, segmentCount, renderSvg)
import System.Directory (createDirectoryIfMissing)
import System.Environment (getArgs)
import System.Exit (exitFailure)
import System.FilePath (takeDirectory)
import Text.Read (readMaybe)

usage :: String
usage = unlines
  [ "Запуск: runghc -isrc src/Main.hs X1 Y1 X2 Y2 ГЛУБИНА ФАЙЛ.svg"
  , "Пример: runghc -isrc src/Main.hs 80 320 920 320 3 output/koch_3.svg"
  ]

main :: IO ()
main = do
  args <- getArgs
  case args of
    [sx1, sy1, sx2, sy2, sDepth, filename] ->
      case (readMaybe sx1, readMaybe sy1, readMaybe sx2,
            readMaybe sy2, readMaybe sDepth) of
        (Just x1, Just y1, Just x2, Just y2, Just depth) ->
          case kochVertices depth (Point x1 y1) (Point x2 y2) of
            Left message -> putStrLn ("Ошибка: " ++ message) >> exitFailure
            Right vertices -> do
              createDirectoryIfMissing True (takeDirectory filename)
              writeFile filename (renderSvg vertices)
              putStrLn "Кривая Коха построена"
              putStrLn ("Глубина: " ++ show (depth :: Int))
              putStrLn ("Сегментов (4^n): " ++ show (segmentCount depth))
              putStrLn ("Вершин: " ++ show (length vertices))
              putStrLn ("SVG сохранён: " ++ filename)
        _ -> putStrLn ("Ошибка: неверные координаты или глубина\n" ++ usage) >> exitFailure
    _ -> putStrLn usage >> exitFailure

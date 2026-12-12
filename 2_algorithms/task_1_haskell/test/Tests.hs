module Main (main) where

import Koch (Point (..), kochVertices, segmentCount, renderSvg)
import Control.Monad (unless)
import Data.List (isInfixOf)
import System.Exit (exitFailure)

p0, p1 :: Point
p0 = Point 0 0
p1 = Point 9 0

points :: Int -> [Point]
points depth = case kochVertices depth p0 p1 of
  Right vertices -> vertices
  Left message -> error message

near :: Double -> Double -> Bool
near a b = abs (a - b) < 1e-10

check :: (String, Bool) -> IO Bool
check (name, passed) = do
  putStrLn ((if passed then "OK: " else "FAIL: ") ++ name)
  return passed

main :: IO ()
main = do
  let d0 = points 0
      d1 = points 1
      d2 = points 2
      d3 = points 3
      svg = renderSvg d2
      checks =
        [ ("глубина 0: один сегмент", length d0 == 2)
        , ("глубина 1: четыре сегмента", length d1 == 5)
        , ("глубина 2: шестнадцать сегментов", length d2 == 17)
        , ("глубина 3: шестьдесят четыре сегмента", length d3 == 65)
        , ("формула количества сегментов 4^n", all (\n -> fromIntegral (length (points n) - 1) == segmentCount n) [0..4])
        , ("начальная вершина сохранена", head d3 == p0)
        , ("конечная вершина сохранена", last d3 == p1)
        , ("первая треть: x = 3", pointX (d1 !! 1) == 3)
        , ("вторая треть: x = 6", pointX (d1 !! 3) == 6)
        , ("вершина выступа: x = 4.5", near (pointX (d1 !! 2)) 4.5)
        , ("выступ направлен вверх", pointY (d1 !! 2) < 0)
        , ("нулевая глубина без нового выступа", d0 == [p0, p1])
        , ("запрет отрицательной глубины", either (const True) (const False) (kochVertices (-1) p0 p1))
        , ("ограничение слишком большой глубины", either (const True) (const False) (kochVertices 8 p0 p1))
        , ("запрет совпадающих точек", either (const True) (const False) (kochVertices 2 p0 p0))
        , ("запрет бесконечных координат", either (const True) (const False) (kochVertices 1 (Point (1/0) 0) p1))
        , ("SVG содержит тег svg", "<svg" `isInfixOf` svg)
        , ("SVG содержит polyline", "<polyline" `isInfixOf` svg)
        , ("SVG задаёт viewBox", "viewBox=" `isInfixOf` svg)
        , ("SVG замыкает документ", "</svg>" `isInfixOf` svg)
        ]
  results <- mapM check checks
  let passed = length (filter id results)
  putStrLn ("ИТОГО: " ++ show passed ++ " из " ++ show (length checks) ++ " тестов пройдено")
  unless (and results) exitFailure

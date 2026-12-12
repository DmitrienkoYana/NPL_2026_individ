module Koch
  ( Point (..)
  , kochVertices
  , segmentCount
  , renderSvg
  ) where

import Text.Printf (printf)

-- A point in the plane. SVG uses a downward-pointing Y axis.
data Point = Point
  { pointX :: Double
  , pointY :: Double
  } deriving (Eq, Show)

-- Linear interpolation: t = 1/3 or 2/3 divides the segment into thirds.
interpolate :: Point -> Point -> Double -> Point
interpolate a b t = Point
  (pointX a + t * (pointX b - pointX a))
  (pointY a + t * (pointY b - pointY a))

-- Four smaller segments replace the original one.
splitSegment :: Point -> Point -> [(Point, Point)]
splitSegment a b =
  let p = interpolate a b (1 / 3)
      q = interpolate a b (2 / 3)
      dx = pointX q - pointX p
      dy = pointY q - pointY p
      h = sqrt 3 / 2
      -- Rotate the middle third by -60 degrees (upwards in SVG).
      peak = Point
        (pointX p + dx / 2 + h * dy)
        (pointY p + dy / 2 - h * dx)
  in [(a, p), (p, peak), (peak, q), (q, b)]

-- Pure recursion. At depth zero output only the segment's first vertex.
-- The final endpoint is appended exactly once by kochVertices.
kochFrom :: Int -> Point -> Point -> [Point]
kochFrom 0 a _ = [a]
kochFrom depth a b =
  concatMap (uncurry (kochFrom (depth - 1))) (splitSegment a b)

kochVertices :: Int -> Point -> Point -> Either String [Point]
kochVertices depth a b
  | depth < 0 = Left "Глубина рекурсии не может быть отрицательной"
  | depth > 7 = Left "Глубина больше 7: слишком много сегментов для демонстрации"
  | not (all isFinite [pointX a, pointY a, pointX b, pointY b]) =
      Left "Координаты должны быть конечными числами"
  | a == b = Left "Начало и конец отрезка должны различаться"
  | otherwise = Right (kochFrom depth a b ++ [b])
  where
    isFinite x = not (isNaN x || isInfinite x)

segmentCount :: Int -> Integer
segmentCount depth = 4 ^ depth

-- Draw the entire polyline. viewBox includes a margin even for negative Y.
renderSvg :: [Point] -> String
renderSvg points = unlines
  [ "<?xml version=\"1.0\" encoding=\"UTF-8\"?>"
  , printf "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"%.3f %.3f %.3f %.3f\" width=\"900\" height=\"420\">" viewX viewY viewW viewH
  , printf "  <rect x=\"%.3f\" y=\"%.3f\" width=\"%.3f\" height=\"%.3f\" fill=\"#f6faff\"/>" viewX viewY viewW viewH
  , "  <polyline fill=\"none\" stroke=\"#2563a6\" stroke-width=\"2\" stroke-linecap=\"round\" stroke-linejoin=\"round\""
  , "            points=\"" ++ unwords (map formatPoint points) ++ "\"/>"
  , "</svg>"
  ]
  where
    xs = map pointX points
    ys = map pointY points
    margin = 24.0 :: Double
    viewX = minimum xs - margin
    viewY = minimum ys - margin
    viewW = max 1 (maximum xs - minimum xs) + 2 * margin
    viewH = max 1 (maximum ys - minimum ys) + 2 * margin
    formatPoint p = printf "%.3f,%.3f" (pointX p) (pointY p)

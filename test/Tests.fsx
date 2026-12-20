#load "../src/Converter.fs"
open Converter
let mutable count = 0
let check name condition =
    if not condition then failwithf "FAIL: %s" name
    count <- count + 1
    printfn "OK %d: %s" count name
let raises f = try f() |> ignore; false with _ -> true
let gpx points = "<gpx><trk><trkseg>" + points + "</trkseg></trk></gpx>"
let pts = parseGPX(gpx "<trkpt lat='51' lon='30'/><trkpt lat='52' lon='31'/>")
check "две точки" (pts.Length = 2)
check "порядок сохранён" (List.head pts = (51.0, 30.0))
let svg = renderSVG 400 250 pts
check "SVG разметка" (svg.Contains("<svg"))
check "линия трека" (svg.Contains("<polyline"))
check "начало и конец" (svg.Contains("green") && svg.Contains("red"))
check "пустой трек" ((renderSVG 200 100 []).Contains("Пустой трек"))
check "одна точка" (not ((renderSVG 200 100 [(50.0,30.0)]).Contains("<polyline")))
check "неверная широта" (raises (fun () -> parseGPX(gpx "<trkpt lat='95' lon='30'/>") ))
check "нет longitude" (raises (fun () -> parseGPX(gpx "<trkpt lat='50'/>") ))
check "неверный размер" (raises (fun () -> renderSVG 20 100 pts))
printfn "ИТОГО: %d проверок пройдено" count

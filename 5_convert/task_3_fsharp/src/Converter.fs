module Converter
open System
open System.Xml.Linq
open System.Globalization

let invariant = CultureInfo.InvariantCulture
let private local (element: XElement) = element.Name.LocalName
let private parseDouble (value: string) =
    match Double.TryParse(value, NumberStyles.Float, invariant) with
    | true, number when Double.IsFinite number -> number
    | _ -> failwithf "Некорректная координата: %s" value

let parseGPX (content: string) : (float * float) list =
    let doc = XDocument.Parse(content)
    doc.Descendants()
    |> Seq.filter (fun e -> local e = "trkpt" && (e.Ancestors() |> Seq.exists (fun a -> local a = "trkseg")))
    |> Seq.map (fun e ->
        let latAttr = e.Attribute(XName.Get("lat"))
        let lonAttr = e.Attribute(XName.Get("lon"))
        if isNull latAttr || isNull lonAttr then failwith "У точки отсутствует lat или lon"
        let lat, lon = parseDouble latAttr.Value, parseDouble lonAttr.Value
        if lat < -90.0 || lat > 90.0 || lon < -180.0 || lon > 180.0 then failwith "Координаты вне диапазона"
        lat, lon)
    |> Seq.toList

let renderSVG (width: int) (height: int) (points: (float * float) list) : string =
    if width < 40 || height < 40 then invalidArg "size" "Размер должен быть не меньше 40×40"
    let header = sprintf "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\" viewBox=\"0 0 %d %d\">" width height width height
    let footer = "</svg>\n"
    if List.isEmpty points then header + "\n<!-- Пустой трек -->\n" + footer
    else
        let lats = points |> List.map fst
        let lons = points |> List.map snd
        let minLat, maxLat = List.min lats, List.max lats
        let minLon, maxLon = List.min lons, List.max lons
        let padding = 20.0
        let availableW, availableH = float width - 2.0 * padding, float height - 2.0 * padding
        let spanX, spanY = maxLon - minLon, maxLat - minLat
        let scale =
            match spanX = 0.0, spanY = 0.0 with
            | true, true -> 1.0
            | true, false -> availableH / spanY
            | false, true -> availableW / spanX
            | false, false -> min (availableW / spanX) (availableH / spanY)
        let drawnW, drawnH = spanX * scale, spanY * scale
        let offsetX = padding + (availableW - drawnW) / 2.0
        let offsetY = padding + (availableH - drawnH) / 2.0
        let coord (lat, lon) = offsetX + (lon - minLon) * scale, offsetY + (maxLat - lat) * scale
        let xy = points |> List.map coord
        let num (x: float) = x.ToString("0.###", invariant)
        let asPoint (x, y) = num x + "," + num y
        let circles =
            match xy with
            | [] -> ""
            | head :: _ ->
                let ending = List.last xy
                let marker color (x,y) = sprintf "<circle cx=\"%s\" cy=\"%s\" r=\"5\" fill=\"%s\"/>" (num x) (num y) color
                marker "green" head + "\n" + marker "red" ending
        let path = if xy.Length > 1 then "<polyline points=\"" + (xy |> List.map asPoint |> String.concat " ") + "\" fill=\"none\" stroke=\"#2557a7\" stroke-width=\"3\"/>\n" else ""
        header + "\n" + path + circles + "\n" + footer

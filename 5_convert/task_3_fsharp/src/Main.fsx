#load "Converter.fs"
open System
open System.IO

let args = fsi.CommandLineArgs |> Array.skip 1
if args.Length <> 4 then
    eprintfn "Использование: dotnet fsi src/Main.fsx INPUT.gpx OUTPUT.svg WIDTH HEIGHT"
    exit 2
try
    let width = int args.[2]
    let height = int args.[3]
    let content = File.ReadAllText(args.[0])
    let points = Converter.parseGPX content
    let svg = Converter.renderSVG width height points
    let dir = Path.GetDirectoryName(Path.GetFullPath(args.[1]))
    Directory.CreateDirectory(dir) |> ignore
    File.WriteAllText(args.[1], svg)
    printfn "Готово: точек %d, файл %s" points.Length args.[1]
with ex ->
    eprintfn "Ошибка: %s" ex.Message
    exit 1

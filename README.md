# 5.3 — F#: GPX-трек → SVG

Извлекает точки `<trkpt lat="..." lon="...">` внутри сегментов `<trkseg>`, масштабирует координаты в заданную ширину/высоту SVG с равномерным масштабом и отступами. Ось широты перевёрнута (север сверху). Зелёная точка — начало, красная — конец. Пустой трек даёт пустую SVG, одиночная точка — маркеры без линии. Это схема, не картографическая проекция.

## Запуск (из корня задания)

```bash
dotnet --version
dotnet fsi src/Main.fsx data/track.gpx output/track.svg 640 420
head -c 400 output/track.svg
```

## Тесты и ошибка

```bash
dotnet fsi test/Tests.fsx
dotnet fsi src/Main.fsx data/empty.gpx output/empty.svg 500 300
dotnet fsi src/Main.fsx data/invalid.gpx output/bad.svg 500 300
```

Последняя команда должна завершиться ошибкой.

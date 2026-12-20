import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

struct Rectangle: Equatable {
    let id: String
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    let fill: String
}

enum ConvertError: Error, LocalizedError {
    case invalid(String)
    var errorDescription: String? {
        switch self { case .invalid(let message): return message }
    }
}

final class RectParser: NSObject, XMLParserDelegate {
    private(set) var rectangles: [Rectangle] = []
    private(set) var errorMessage: String?

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attrs: [String: String]) {
        let localName = elementName.split(separator: ":").last.map(String.init) ?? elementName
        guard localName == "rect", errorMessage == nil else { return }
        let index = rectangles.count + 1
        func numeric(_ name: String, defaultValue: Double? = nil) -> Double? {
            guard let raw = attrs[name] else { return defaultValue }
            guard let value = Double(raw.trimmingCharacters(in: .whitespacesAndNewlines)),
                  value.isFinite else { return nil }
            return value
        }
        guard let x = numeric("x", defaultValue: 0),
              let y = numeric("y", defaultValue: 0),
              let width = numeric("width"),
              let height = numeric("height"),
              width > 0, height > 0 else {
            errorMessage = "Прямоугольник #\(index): неверные координаты или размеры"
            parser.abortParsing()
            return
        }
        if attrs["transform"] != nil {
            errorMessage = "Прямоугольник #\(index): transform не поддерживается"
            parser.abortParsing()
            return
        }
        let id = attrs["id"] ?? "rect_\(index)"
        let fill = attrs["fill"] ?? "none"
        if [id, fill].contains(where: { $0.contains("\t") || $0.contains("\n") || $0.contains("\r") }) {
            errorMessage = "Прямоугольник #\(index): запрещён перевод строки или табуляция в атрибуте"
            parser.abortParsing()
            return
        }
        rectangles.append(Rectangle(id: id, x: x, y: y, width: width, height: height, fill: fill))
    }
}

func parseSVG(_ data: Data) throws -> [Rectangle] {
    let delegate = RectParser()
    let parser = XMLParser(data: data)
    parser.delegate = delegate
    // Запрещаем загрузку внешних DTD (XMLParser не должен запрашивать внешние ресурсы).
    parser.shouldResolveExternalEntities = false
    let success = parser.parse()
    if let message = delegate.errorMessage { throw ConvertError.invalid(message) }
    guard success else { throw ConvertError.invalid("Некорректный XML: \(parser.parserError?.localizedDescription ?? "ошибка разбора")") }
    return delegate.rectangles
}

func formatNumber(_ n: Double) -> String { String(n) }
func renderTSV(_ rows: [Rectangle]) -> String {
    let header = "id\tx\ty\twidth\theight\tfill"
    let lines = rows.map { "\($0.id)\t\(formatNumber($0.x))\t\(formatNumber($0.y))\t\(formatNumber($0.width))\t\(formatNumber($0.height))\t\($0.fill)" }
    return ([header] + lines).joined(separator: "\n") + "\n"
}

func convert(input: String, output: String) throws -> Int {
    let rectangles = try parseSVG(Data(contentsOf: URL(fileURLWithPath: input)))
    let content = renderTSV(rectangles)
    let url = URL(fileURLWithPath: output)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try content.write(to: url, atomically: true, encoding: .utf8)
    return rectangles.count
}

import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

func test(_ name: String, _ body: () throws -> Bool) {
    do {
        guard try body() else { fatalError("FAIL: \(name)") }
        print("OK: \(name)")
    } catch { fatalError("FAIL: \(name): \(error)") }
}
func data(_ text: String) -> Data { Data(text.utf8) }
func raises(_ text: String) -> Bool {
    do { _ = try parseSVG(data(text)); return false }
    catch { return true }
}
@main
struct TestMain {
 static func main() {
test("два прямоугольника") {
    let r = try parseSVG(data("<svg><rect id='a' x='2' y='3' width='4' height='5' fill='red'/><rect width='1' height='2'/></svg>"))
    return r.count == 2 && r[0].id == "a" && r[1].x == 0 && r[1].y == 0 && r[1].fill == "none"
}
test("корректный TSV") {
    let r = try parseSVG(data("<svg><rect width='1' height='2'/></svg>"))
    return renderTSV(r).contains("rect_1\t0.0\t0.0\t1.0\t2.0\tnone")
}
test("пустой SVG") { try parseSVG(data("<svg/>" )).isEmpty }
test("отрицательный размер") { raises("<svg><rect width='-1' height='3'/></svg>") }
test("нулевая высота") { raises("<svg><rect width='1' height='0'/></svg>") }
test("нет ширины") { raises("<svg><rect height='1'/></svg>") }
test("ошибка XML") { raises("<svg><rect></svg>") }
test("transform не поддерживается") { raises("<svg><rect width='1' height='1' transform='rotate(5)'/></svg>") }
test("некорректная координата") { raises("<svg><rect x='bad' width='1' height='1'/></svg>") }
print("ИТОГО: 9 тестов пройдено")
 }
}

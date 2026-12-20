import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

@main
struct Main {
    static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        if args.count != 2 {
            fputs("Использование: ./build/svg_to_tsv INPUT.svg OUTPUT.tsv\n", stderr)
            exit(2)
        }
        do {
            let count = try convert(input: args[0], output: args[1])
            print("Готово: прямоугольников \(count), файл \(args[1])")
        } catch {
            fputs("Ошибка: \(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }
}

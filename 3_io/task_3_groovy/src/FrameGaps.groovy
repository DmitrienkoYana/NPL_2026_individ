/** Поиск отсутствующих кадров между минимальным и максимальным номером. */
class FrameGaps {
    static final int MAX_FRAME = 1000000000

    /** Считывает номера кадров, проверяет строки и удаляет дубликаты. */
    static List<Integer> readFrames(File input) {
        if (!input.isFile()) {
            throw new IllegalArgumentException("Входной файл не найден: ${input.path}")
        }
        List<Integer> frames = []
        int lineNumber = 0
        input.eachLine('UTF-8') { String raw ->
            lineNumber++
            String value = raw.trim()
            if (!(value ==~ /[0-9]+/)) {
                throw new IllegalArgumentException("Строка ${lineNumber}: ожидается неотрицательное целое число")
            }
            BigInteger parsed = new BigInteger(value)
            if (parsed > MAX_FRAME) {
                throw new IllegalArgumentException("Строка ${lineNumber}: номер кадра больше ${MAX_FRAME}")
            }
            frames.add(parsed.intValue())
        }
        if (frames.isEmpty()) {
            throw new IllegalArgumentException('Входной файл пуст')
        }
        return frames.toSet().toList().sort()
    }

    /** Преобразует список отсортированных уникальных кадров в интервалы пропусков. */
    static List<String> findGaps(List<Integer> sortedUniqueFrames) {
        if (sortedUniqueFrames == null || sortedUniqueFrames.isEmpty()) {
            throw new IllegalArgumentException('Список кадров пуст')
        }
        List<String> missing = []
        for (int i = 1; i < sortedUniqueFrames.size(); i++) {
            int from = sortedUniqueFrames[i - 1] + 1
            int to = sortedUniqueFrames[i] - 1
            if (from <= to) {
                missing.add(from == to ? "${from}" : "${from}-${to}")
            }
        }
        return missing
    }

    /** Сохраняет интервалы по одному в строке, пустой список — пустой файл. */
    static void writeGaps(File output, List<String> missing) {
        File parent = output.absoluteFile.parentFile
        if (!parent.exists() && !parent.mkdirs()) {
            throw new IOException("Не удалось создать каталог: ${parent.path}")
        }
        output.setText(missing ? missing.join('\n') + '\n' : '', 'UTF-8')
    }

    static Map analyze(File input, File output) {
        List<Integer> numbers = readFrames(input)
        List<String> gaps = findGaps(numbers)
        writeGaps(output, gaps)
        return [count: numbers.size(), first: numbers.first(), last: numbers.last(), gaps: gaps]
    }
}

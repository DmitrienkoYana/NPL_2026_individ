/** Запуск: groovy -cp src test/Tests.groovy */
int checks = 0
int passed = 0
def check = { String title, Closure testBlock ->
    checks++
    try {
        testBlock.call()
        passed++
        println "OK ${checks}: ${title}"
    } catch (Throwable ex) {
        System.err.println("FAIL ${checks}: ${title}: ${ex.message}")
        System.exit(1)
    }
}
def errorContains = { String word, Closure action ->
    try {
        action.call()
        assert false : 'Ожидалась ошибка'
    } catch (IllegalArgumentException ex) {
        assert ex.message.contains(word)
    }
}
File dir = java.nio.file.Files.createTempDirectory('groovy-frames-tests-').toFile()
dir.deleteOnExit()
File sample = new File('data/frames.txt')
File complete = new File('data/complete.txt')
List<Integer> numbers = FrameGaps.readFrames(sample)
List<String> expected = ['13-15', '18', '20-22', '26-29', '31-34', '37-39']

check('файл примера считывается') { assert numbers }
check('уникальных кадров 13') { assert numbers.size() == 13 }
check('начало диапазона 10') { assert numbers.first() == 10 }
check('конец диапазона 40') { assert numbers.last() == 40 }
check('номера отсортированы') { assert numbers == numbers.sort() }
check('повторы удалены') { assert numbers.toSet().size() == numbers.size() }
check('все шесть интервалов найдены') { assert FrameGaps.findGaps(numbers) == expected }
check('одиночный пропуск 18') { assert FrameGaps.findGaps(numbers).any { it.toString() == '18' } }
check('интервал 13-15') { assert FrameGaps.findGaps(numbers).first() == '13-15' }
check('интервал 37-39') { assert FrameGaps.findGaps(numbers).last() == '37-39' }
check('не включать 9 и 41') { assert !FrameGaps.findGaps(numbers).contains('9') && !FrameGaps.findGaps(numbers).contains('41') }
check('два соседних номера без пропусков') { assert FrameGaps.findGaps([4, 5]) == [] }
check('один кадр без пропусков') { assert FrameGaps.findGaps([7]) == [] }
check('ровно один пропуск') { assert FrameGaps.findGaps([2, 4]) == ['3'] }
check('длинный интервал') { assert FrameGaps.findGaps([0, 9]) == ['1-8'] }
check('нет пропусков в другом примере') { assert FrameGaps.findGaps(FrameGaps.readFrames(complete)) == [] }
check('повторы не меняют непрерывный список') { assert FrameGaps.readFrames(complete) == [4, 5, 6, 7] }
check('разрешён номер ноль') {
    File x = new File(dir, 'zero.txt'); x.setText('1\n0\n3\n', 'UTF-8')
    assert FrameGaps.readFrames(x) == [0, 1, 3]
}
check('пробелы вокруг числа допускаются') {
    File x = new File(dir, 'spaces.txt'); x.setText(' 10 \n\t12\t\n', 'UTF-8')
    assert FrameGaps.readFrames(x) == [10, 12]
}
check('ведущие нули допускаются') {
    File x = new File(dir, 'leading.txt'); x.setText('0010\n12\n', 'UTF-8')
    assert FrameGaps.readFrames(x) == [10, 12]
}
check('некорректный отрицательный кадр') { errorContains('Строка 3') { FrameGaps.readFrames(new File('data/invalid.txt')) } }
check('текст вместо номера запрещён') {
    File x = new File(dir, 'words.txt'); x.setText('5\nabc\n', 'UTF-8')
    errorContains('Строка 2') { FrameGaps.readFrames(x) }
}
check('дробный номер запрещён') {
    File x = new File(dir, 'fraction.txt'); x.setText('1\n2.5\n', 'UTF-8')
    errorContains('Строка 2') { FrameGaps.readFrames(x) }
}
check('пустая строка запрещена') {
    File x = new File(dir, 'emptyline.txt'); x.setText('1\n\n2\n', 'UTF-8')
    errorContains('Строка 2') { FrameGaps.readFrames(x) }
}
check('пустой файл выдаёт ошибку') {
    File x = new File(dir, 'empty.txt'); x.setText('', 'UTF-8')
    errorContains('пуст') { FrameGaps.readFrames(x) }
}
check('отсутствующий файл выдаёт ошибку') { errorContains('не найден') { FrameGaps.readFrames(new File(dir, 'no-file.txt')) } }
check('большой номер вне диапазона запрещён') {
    File x = new File(dir, 'big.txt'); x.setText('1\n1000000001\n', 'UTF-8')
    errorContains('больше') { FrameGaps.readFrames(x) }
}
check('запись непустого результата в файл') {
    File x = new File(dir, 'gaps.txt'); FrameGaps.writeGaps(x, expected)
    assert x.getText('UTF-8').readLines() == expected
}
check('пустой результат создаёт пустой файл') {
    File x = new File(dir, 'empty-result.txt'); FrameGaps.writeGaps(x, [])
    assert x.isFile() && x.length() == 0
}
check('автоматическое создание выходной папки') {
    File x = new File(dir, 'nested/missing.txt'); FrameGaps.writeGaps(x, ['1'])
    assert x.getText('UTF-8') == '1\n'
}
check('основная функция возвращает 6 диапазонов') {
    File x = new File(dir, 'final.txt'); assert FrameGaps.analyze(sample, x).gaps.size() == 6
}
check('основная функция сохраняет правильный отчёт') {
    File x = new File(dir, 'final2.txt'); FrameGaps.analyze(sample, x)
    assert x.getText('UTF-8').readLines() == expected
}
println "ИТОГО: ${passed} из ${checks} тестов пройдено"

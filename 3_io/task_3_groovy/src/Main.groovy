/** Командная строка: groovy -cp src src/Main.groovy data/frames.txt output/missing.txt */
if (args.length != 2) {
    System.err.println('Использование: groovy -cp src src/Main.groovy ВХОД.txt ВЫХОД.txt')
    System.exit(2)
}

try {
    def result = FrameGaps.analyze(new File(args[0]), new File(args[1]))
    println 'ПОИСК ПРОПУЩЕННЫХ КАДРОВ'
    println "Уникальных номеров: ${result.count}"
    println "Первый кадр: ${result.first}"
    println "Последний кадр: ${result.last}"
    println "Диапазонов пропусков: ${result.gaps.size()}"
    if (result.gaps.isEmpty()) {
        println 'Пропущенных кадров нет.'
    } else {
        println 'Пропуски:'
        result.gaps.each { println "  ${it}" }
    }
    println "Результат сохранён: ${args[1]}"
} catch (Exception ex) {
    System.err.println("Ошибка: ${ex.message}")
    System.exit(1)
}

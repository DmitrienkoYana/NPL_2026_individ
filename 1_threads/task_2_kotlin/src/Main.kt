import java.nio.charset.StandardCharsets
import java.nio.file.Files
import java.nio.file.Path
import java.util.concurrent.Callable
import java.util.concurrent.Executors
import kotlin.system.exitProcess

// Possible results of an EAN-13 check.
enum class Status { VALID, INVALID, FORMAT_ERROR }

// Result for one input line, including the expected check digit.
data class BarcodeResult(
    val code: String,
    val status: Status,
    val expectedDigit: Int? = null
)

// Compute the 13th digit from the first 12 digits of EAN-13.
fun checkDigit(firstTwelve: String): Int {
    require(firstTwelve.length == 12 && firstTwelve.all { it in '0'..'9' })
    var sum = 0
    for (index in firstTwelve.indices) {
        val digit = firstTwelve[index] - '0'
        val weight = if (index % 2 == 0) 1 else 3
        sum += digit * weight
    }
    return (10 - sum % 10) % 10
}

// Distinguish an invalid check digit from malformed input.
fun checkBarcode(code: String): BarcodeResult {
    if (code.length != 13 || !code.all { it in '0'..'9' }) {
        return BarcodeResult(code, Status.FORMAT_ERROR)
    }
    val expected = checkDigit(code.substring(0, 12))
    val actual = code[12] - '0'
    val status = if (actual == expected) Status.VALID else Status.INVALID
    return BarcodeResult(code, status, expected)
}

// Reference implementation without concurrency.
fun checkSequential(codes: List<String>): List<BarcodeResult> =
    codes.map(::checkBarcode)

// Each code is an independent task; Future.get preserves input order.
fun checkParallel(codes: List<String>, threads: Int): List<BarcodeResult> {
    require(threads > 0) { "Количество потоков должно быть положительным" }
    val executor = Executors.newFixedThreadPool(threads)
    return try {
        val futures = codes.map { code ->
            executor.submit(Callable { checkBarcode(code) })
        }
        futures.map { it.get() }
    } finally {
        executor.shutdown()
    }
}

// Print the results and their totals.
fun printReport(results: List<BarcodeResult>, threads: Int, same: Boolean) {
    println("Проверка штрихкодов EAN-13")
    println("Потоков: $threads")
    println("№  Штрихкод         Результат")
    println("----------------------------------------------")
    for ((index, result) in results.withIndex()) {
        val label = when (result.status) {
            Status.VALID -> "ВЕРНЫЙ"
            Status.INVALID -> "НЕВЕРНЫЙ (ожидалась цифра ${result.expectedDigit})"
            Status.FORMAT_ERROR -> "ОШИБКА ФОРМАТА"
        }
        val visibleCode = if (result.code.isEmpty()) "<пустая строка>" else result.code
        println("${index + 1}. $visibleCode — $label")
    }
    println("----------------------------------------------")
    println("Корректных: ${results.count { it.status == Status.VALID }}")
    println("Неверная контрольная цифра: ${results.count { it.status == Status.INVALID }}")
    println("Ошибок формата: ${results.count { it.status == Status.FORMAT_ERROR }}")
    println("Совпадение с последовательной проверкой: ${if (same) "ДА" else "НЕТ"}")
}

fun main(args: Array<String>) {
    if (args.size != 2) {
        System.err.println("Запуск: java -jar build/ean13.jar ФАЙЛ ЧИСЛО_ПОТОКОВ")
        exitProcess(2)
    }
    val threads = args[1].toIntOrNull()
    if (threads == null || threads <= 0) {
        System.err.println("Ошибка: укажите положительное число потоков")
        exitProcess(2)
    }
    try {
        val codes = Files.readAllLines(Path.of(args[0]), StandardCharsets.UTF_8)
        val parallel = checkParallel(codes, threads)
        val sequential = checkSequential(codes)
        printReport(parallel, threads, parallel == sequential)
        if (parallel != sequential) exitProcess(1)
    } catch (e: Exception) {
        System.err.println("Ошибка чтения или обработки: ${e.message}")
        exitProcess(1)
    }
}

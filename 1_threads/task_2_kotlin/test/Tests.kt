// Tests use only the standard Kotlin and Java libraries.
private var passed = 0

private fun checkTest(name: String, block: () -> Unit) {
    block()
    passed++
    println("OK: $name")
}

fun main() {
    checkTest("эталонный EAN-13") {
        check(checkDigit("400638133393") == 1)
        check(checkBarcode("4006381333931").status == Status.VALID)
    }
    checkTest("ошибка контрольной цифры") {
        val result = checkBarcode("4006381333932")
        check(result.status == Status.INVALID)
        check(result.expectedDigit == 1)
    }
    checkTest("ошибки формата") {
        check(checkBarcode("400638133393").status == Status.FORMAT_ERROR)
        check(checkBarcode("40063813A3931").status == Status.FORMAT_ERROR)
        check(checkBarcode("").status == Status.FORMAT_ERROR)
    }
    checkTest("нулевые цифры и начальный ноль") {
        check(checkBarcode("0000000000000").status == Status.VALID)
        check(checkBarcode("0123456789012").status == Status.VALID)
    }
    checkTest("порядок и совпадение результатов при разном числе потоков") {
        val codes = listOf("5901234123457", "4006381333932", "", "0000000000000")
        check(checkParallel(codes, 1) == checkSequential(codes))
        check(checkParallel(codes, 3) == checkSequential(codes))
        check(checkParallel(codes, 8) == checkSequential(codes))
    }
    checkTest("неположительное число потоков") {
        var rejected = false
        try {
            checkParallel(listOf("4006381333931"), 0)
        } catch (_: IllegalArgumentException) {
            rejected = true
        }
        check(rejected)
    }
    println("ИТОГО: $passed тестов пройдено")
}

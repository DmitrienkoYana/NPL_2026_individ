object Tests {
  def main(args: Array[String]): Unit = {
    var passed = 0
    def check(label: String)(expr: => Boolean): Unit = {
      assert(expr, label)
      passed += 1
      println(s"OK $passed: $label")
    }
    def fails(fn: => Any): Boolean = try { fn; false } catch { case _: IllegalArgumentException => true }
    val row = LogConverter.parseLine("2026-12-19|INFO|Начали|успешно", 1)
    check("дата")(row.date == "2026-12-19")
    check("уровень")(row.level == "INFO")
    check("дополнительный разделитель сохраняется")(row.message == "Начали|успешно")
    check("экранирование кавычек")(LogConverter.escapeJSON("a\"b") == "a\\\"b")
    check("экранирование обратного слеша")(LogConverter.escapeJSON("a\\b") == "a\\\\b")
    check("экранирование табуляции")(LogConverter.escapeJSON("a\tb") == "a\\tb")
    check("JSON содержит поля")(LogConverter.json(row).contains("\"message\":\"Начали|успешно\""))
    check("пустой ввод")(LogConverter.convert(Seq.empty).isEmpty)
    check("неполная строка")(fails(LogConverter.parseLine("bad", 2)))
    check("пустой уровень")(fails(LogConverter.parseLine("2026-12-19||msg", 2)))
    check("неверная дата")(fails(LogConverter.parseLine("2026-02-31|INFO|msg", 2)))
    check("неверный уровень")(fails(LogConverter.parseLine("2026-12-19|WHAT|msg", 2)))
    check("пустая строка")(fails(LogConverter.convert(Seq(""))))
    println(s"ИТОГО: $passed проверок пройдено")
  }
}

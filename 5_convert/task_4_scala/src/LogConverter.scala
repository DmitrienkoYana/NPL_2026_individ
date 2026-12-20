import java.nio.charset.StandardCharsets
import java.nio.file.{Files, Paths}
import scala.jdk.CollectionConverters._

object LogConverter {
  case class Entry(date: String, level: String, message: String)

  def parseLine(line: String, number: Int): Entry = {
    val first = line.indexOf('|')
    val second = if (first < 0) -1 else line.indexOf('|', first + 1)
    if (first < 0 || second < 0) throw new IllegalArgumentException(s"Строка $number: нужны поля дата|уровень|сообщение")
    val date = line.substring(0, first).trim
    val level = line.substring(first + 1, second).trim
    val message = line.substring(second + 1) // остальные | — часть сообщения
    if (date.isEmpty || level.isEmpty) throw new IllegalArgumentException(s"Строка $number: пустая дата или уровень")
    // Разбор даты ISO для выявления некорректных дат.
    try java.time.LocalDate.parse(date)
    catch { case _: java.time.format.DateTimeParseException => throw new IllegalArgumentException(s"Строка $number: неверная дата") }
    if (!Set("DEBUG", "INFO", "WARN", "ERROR").contains(level))
      throw new IllegalArgumentException(s"Строка $number: неизвестный уровень $level")
    Entry(date, level, message)
  }

  def escapeJSON(value: String): String = {
    val out = new StringBuilder
    value.foreach {
      case '"' => out.append("\\\"")
      case '\\' => out.append("\\\\")
      case '\n' => out.append("\\n")
      case '\r' => out.append("\\r")
      case '\t' => out.append("\\t")
      case c if c < ' ' => out.append(f"\\u${c.toInt}%04x")
      case c => out.append(c)
    }
    out.toString
  }

  def json(entry: Entry): String =
    s"""{"date":"${escapeJSON(entry.date)}","level":"${escapeJSON(entry.level)}","message":"${escapeJSON(entry.message)}"}"""

  def convert(lines: Seq[String]): Seq[String] =
    lines.zipWithIndex.map { case (line, i) =>
      if (line.isEmpty) throw new IllegalArgumentException(s"Строка ${i + 1}: пустая строка")
      json(parseLine(line, i + 1))
    }

  def main(args: Array[String]): Unit = {
    if (args.length != 2) { System.err.println("Использование: scala src/LogConverter.scala INPUT.log OUTPUT.jsonl"); sys.exit(2) }
    try {
      val lines = Files.readAllLines(Paths.get(args(0)), StandardCharsets.UTF_8).asScala.toSeq
      val result = convert(lines)
      val destination = Paths.get(args(1)).toAbsolutePath
      if (destination.getParent != null) Files.createDirectories(destination.getParent)
      Files.write(destination, result.asJava, StandardCharsets.UTF_8)
      println(s"Готово: записей ${result.size}, файл ${args(1)}")
    } catch { case e: Exception => System.err.println(s"Ошибка: ${e.getMessage}"); sys.exit(1) }
  }
}

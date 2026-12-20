module converter;
import std.algorithm : splitter;
import std.array : array;
import std.conv : to;
import std.exception : enforce;
import std.format : format;
import std.math : isFinite;
import std.string : split, strip, replace;

alias Matrix = double[][];

Matrix parseMatrix(string raw) {
    auto lines = raw.replace("\r\n", "\n").split("\n");
    Matrix matrix;
    foreach (lineNumber, line; lines) {
        if (lineNumber == lines.length - 1 && line.length == 0) continue;
        enforce(line.strip.length > 0, format("Пустая строка %s", lineNumber + 1));
        double[] row;
        foreach (cell; line.split(",")) {
            auto value = cell.strip;
            enforce(value.length > 0, format("Пустое значение в строке %s", lineNumber + 1));
            try {
                auto x = value.to!double;
                enforce(x.isFinite, "Нечисловое значение: " ~ value);
                row ~= x;
            } catch (Exception e) {
                throw new Exception(format("Строка %s: неверное число '%s'", lineNumber + 1, value));
            }
        }
        matrix ~= row;
    }
    enforce(matrix.length > 0, "Матрица пуста");
    foreach (i, row; matrix) {
        enforce(row.length == matrix.length, format("Матрица не квадратная: строка %s", i + 1));
    }
    return matrix;
}

string toTsv(Matrix matrix) {
    string result = "source\ttarget\tweight\n";
    foreach (i, row; matrix) {
        foreach (j, weight; row) {
            if (weight != 0) result ~= format("%s\t%s\t%s\n", i, j, weight);
        }
    }
    return result;
}

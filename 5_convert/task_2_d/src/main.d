import std.file : readText, write, mkdirRecurse;
import std.path : dirName;
import std.stdio : writeln, stderr;
import std.conv : to;
import std.string : splitLines;
import converter;

int main(string[] args) {
    if (args.length != 3) {
        stderr.writeln("Использование: ./matrix_to_edges INPUT.csv OUTPUT.tsv");
        return 2;
    }
    try {
        auto matrix = parseMatrix(readText(args[1]));
        auto output = toTsv(matrix);
        auto directory = dirName(args[2]);
        if (directory.length) mkdirRecurse(directory);
        write(args[2], output);
        writeln("Готово: вершины = ", matrix.length, ", рёбра = ", output.splitLines.length - 1);
        writeln("Файл: ", args[2]);
        return 0;
    } catch (Exception e) {
        stderr.writeln("Ошибка: ", e.msg);
        return 1;
    }
}

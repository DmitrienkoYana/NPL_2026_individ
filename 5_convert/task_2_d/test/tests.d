import converter;
import std.exception : assertThrown;

void main() {
    auto m = parseMatrix("0,2,0\n-1,0,3\n0,0,0\n");
    assert(m.length == 3);
    assert(m[0][1] == 2);
    assert(m[1][0] == -1);
    auto output = toTsv(m);
    assert(output == "source\ttarget\tweight\n0\t1\t2\n1\t0\t-1\n1\t2\t3\n");
    assert(parseMatrix("0\n").length == 1);
    assert(toTsv(parseMatrix("0\n")) == "source\ttarget\tweight\n");
    assertThrown!Exception(parseMatrix("1,2\n3\n"));
    assertThrown!Exception(parseMatrix("a\n"));
    assertThrown!Exception(parseMatrix("\n"));
    assertThrown!Exception(parseMatrix("1,,2\n3,4,5\n6,7,8\n"));
    import std.stdio : writeln;
    writeln("ИТОГО: 9 проверок пройдено");
}

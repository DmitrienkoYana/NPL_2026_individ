#!/usr/bin/env perl
use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));
use FindBin;
use lib "$FindBin::Bin/../src";
use Test::More;
use File::Temp qw(tempfile tempdir);
use File::Spec;
use GradeReport qw(parse_csv_line parse_grade_row analyze_lines read_and_analyze format_report save_report);

my ($fields, $error) = parse_csv_line("Анна,Математика,5\n");
is_deeply($fields, ['Анна', 'Математика', '5'], 'простые CSV-поля');
ok(!defined($error), 'простая CSV-строка без ошибки');
($fields, $error) = parse_csv_line('"Глеб, мл.",Физика,3');
is($fields->[0], 'Глеб, мл.', 'запятая внутри кавычек');
($fields, $error) = parse_csv_line('"Имя ""Псевдоним""",Физика,4');
is($fields->[0], 'Имя "Псевдоним"', 'двойная кавычка внутри поля');
($fields, $error) = parse_csv_line('Анна,Математика,5,');
is(scalar(@$fields), 4, 'пустое поле после запятой сохраняется');
($fields, $error) = parse_csv_line('"Анна,Математика,5');
like($error, qr/незакрытая/, 'ошибка незакрытой кавычки');
($fields, $error) = parse_csv_line('"Анна" x,Математика,5');
like($error, qr/лишние символы/, 'лишние символы после кавычки');
($fields, $error) = parse_csv_line('Ан"на,Физика,4');
like($error, qr/внутри/, 'кавычка вне кавычек запрещена');
my ($row, $reason) = parse_grade_row(' Вера , Физика , 5 ');
is($row->{student}, 'Вера', 'пробелы по краям имени обрезаются');
is($row->{grade}, 5, 'оценка преобразована в число');
($row, $reason) = parse_grade_row(',Физика,4');
like($reason, qr/студент/, 'пустое имя запрещено');
($row, $reason) = parse_grade_row('Анна,,4');
like($reason, qr/предмет/, 'пустой предмет запрещён');
($row, $reason) = parse_grade_row('Анна,Физика,1');
like($reason, qr/от 2 до 5/, 'оценка 1 запрещена');
($row, $reason) = parse_grade_row('Анна,Физика,3.5');
like($reason, qr/целым/, 'дробная оценка запрещена');
($row, $reason) = parse_grade_row('Анна,Физика');
like($reason, qr/ровно три/, 'недостающий столбец');
($row, $reason) = parse_grade_row("\n");
like($reason, qr/пустая/, 'пустая строка диагностируется');

my $data = read_and_analyze("$FindBin::Bin/../data/grades.csv");
is($data->{valid}, 11, 'в примере 11 корректных записей');
is(scalar(@{$data->{errors}}), 4, 'в примере 4 ошибочные строки');
is(scalar(keys %{$data->{students}}), 4, 'в примере четыре студента');
is($data->{sum}, 47, 'сумма оценок 47');
is_deeply([map {$_->{line}} @{$data->{errors}}], [13,14,15,16], 'номера ошибочных строк');
is_deeply($data->{students}{'Анна'}, [5,4,5], 'оценки Анны');
is_deeply($data->{students}{'Глеб, мл.'}, [5,3], 'кавычки имени разобраны правильно');
is($data->{distribution}{5}, 5, 'пятёрок пять');
is($data->{distribution}{4}, 4, 'четвёрок четыре');
is($data->{distribution}{3}, 2, 'троек две');

my $report = format_report($data);
like($report, qr/Общий средний балл: 4\.27/, 'общая средняя оценка');
like($report, qr/Анна: средняя 4\.67; оценок: 3/, 'средняя оценка Анны');
like($report, qr/Глеб, мл\.: средняя 4\.00/, 'отчёт содержит имя с запятой');
like($report, qr/Строка 16: незакрытая кавычка/, 'отчёт содержит предупреждение');
like($report, qr/СРЕДНИЕ ОЦЕНКИ ПО ПРЕДМЕТАМ/, 'отчёт содержит статистику по предметам');

my $dir = tempdir(CLEANUP => 1);
my $output = File::Spec->catfile($dir, 'report.txt');
ok(save_report($output, $report), 'отчёт записан в файл');
open my $in, '<:encoding(UTF-8)', $output or die $!;
my $read_back = do {local $/; <$in>};
close $in;
is($read_back, $report, 'сохранённый отчёт совпадает с консольным');

eval { analyze_lines([]) };
like($@, qr/CSV пуст/, 'пустой файл вызывает ошибку');
eval { analyze_lines(["name,subject,grade\n"]) };
like($@, qr/Неверный заголовок/, 'неверный заголовок вызывает ошибку');
my $empty = analyze_lines(["student,subject,grade\n", "Анна,Физика,0\n"]);
is($empty->{valid}, 0, 'без корректных оценок возвращает ноль записей');
like(format_report($empty), qr/Общий средний балл: 0\.00/, 'нет деления на ноль');

done_testing();

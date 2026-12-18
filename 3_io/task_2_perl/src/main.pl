#!/usr/bin/env perl
use strict;
use warnings;
use utf8;
use open qw(:std :encoding(UTF-8));
use FindBin;
use lib $FindBin::Bin;
use GradeReport qw(read_and_analyze format_report save_report);
use File::Path qw(make_path);
use File::Basename qw(dirname);

sub usage {
    print STDERR "Использование: perl src/main.pl ВХОД.csv ВЫХОД.txt\n";
    print STDERR "Пример: perl src/main.pl data/grades.csv output/report.txt\n";
    exit 2;
}

@ARGV == 2 or usage();
my ($input, $output) = @ARGV;
my $ok = eval {
    my $stats = read_and_analyze($input);
    my $report = format_report($stats);
    print $report;
    my $directory = dirname($output);
    make_path($directory) unless -d $directory;
    save_report($output, $report);
    print "Отчёт сохранён: $output\n";
    1;
};
if (!$ok) {
    my $error = $@ || 'неизвестная ошибка';
    print STDERR "Ошибка: $error";
    exit 1;
}

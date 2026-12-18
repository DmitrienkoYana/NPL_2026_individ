package GradeReport;
use strict;
use warnings;
use utf8;
use Exporter 'import';
our @EXPORT_OK = qw(parse_csv_line parse_grade_row analyze_lines read_and_analyze format_report save_report);

# Supported CSV: one record per physical line, comma delimiter,
# double-quoted fields, doubled quotes inside quoted fields; no multiline fields.
sub parse_csv_line {
    my ($line) = @_;
    $line =~ s/\r?\n\z//;
    my @fields;
    my $field = '';
    my $state = 'start';
    for (my $i = 0; $i < length($line); $i++) {
        my $char = substr($line, $i, 1);
        if ($state eq 'start') {
            if ($char eq ',') {
                push @fields, '';
            } elsif ($char eq '"') {
                $state = 'quoted';
            } else {
                $field .= $char;
                $state = 'plain';
            }
        } elsif ($state eq 'plain') {
            if ($char eq ',') {
                push @fields, $field;
                $field = '';
                $state = 'start';
            } elsif ($char eq '"') {
                return (undef, 'кавычка внутри некавыченного поля');
            } else {
                $field .= $char;
            }
        } elsif ($state eq 'quoted') {
            if ($char eq '"') {
                if ($i + 1 < length($line) && substr($line, $i + 1, 1) eq '"') {
                    $field .= '"';
                    $i++;
                } else {
                    $state = 'after_quote';
                }
            } else {
                $field .= $char;
            }
        } else { # after_quote
            if ($char eq ',') {
                push @fields, $field;
                $field = '';
                $state = 'start';
            } else {
                return (undef, 'лишние символы после закрывающей кавычки');
            }
        }
    }
    return (undef, 'незакрытая кавычка') if $state eq 'quoted';
    push @fields, $field;
    return (\@fields, undef);
}

sub parse_grade_row {
    my ($line) = @_;
    return (undef, 'пустая строка') if $line =~ /^\s*\z/;
    my ($fields, $err) = parse_csv_line($line);
    return (undef, $err) if defined $err;
    return (undef, 'нужно ровно три столбца') unless @$fields == 3;
    my ($student, $subject, $grade) = @$fields;
    for ($student, $subject, $grade) {
        s/^\s+//;
        s/\s+$//;
    }
    return (undef, 'не указан студент') if $student eq '';
    return (undef, 'не указан предмет') if $subject eq '';
    return (undef, 'оценка должна быть целым числом от 2 до 5')
        unless $grade =~ /\A[2-5]\z/;
    return ({ student => $student, subject => $subject, grade => int($grade) }, undef);
}

sub analyze_lines {
    my ($lines) = @_;
    die "CSV пуст: требуется заголовок student,subject,grade\n" unless @$lines;
    my $header = $lines->[0];
    $header =~ s/^\x{FEFF}//;
    my ($columns, $header_error) = parse_csv_line($header);
    die "Неверный заголовок CSV: ожидается student,subject,grade\n"
        if defined($header_error) || @$columns != 3 ||
           join(',', map { lc $_ } @$columns) ne 'student,subject,grade';

    my (%students, %subjects, %counts);
    my ($sum, $valid) = (0, 0);
    my @errors;
    for my $index (1 .. $#$lines) {
        my ($row, $error) = parse_grade_row($lines->[$index]);
        if (defined $error) {
            push @errors, { line => $index + 1, message => $error };
            next;
        }
        my ($name, $subject, $grade) = @{$row}{qw(student subject grade)};
        push @{ $students{$name} }, $grade;
        push @{ $subjects{$subject} }, $grade;
        $counts{$grade}++;
        $sum += $grade;
        $valid++;
    }
    return {
        students => \%students, subjects => \%subjects,
        distribution => \%counts, valid => $valid, errors => \@errors,
        sum => $sum
    };
}

sub read_and_analyze {
    my ($path) = @_;
    open my $in, '<:encoding(UTF-8)', $path
        or die "Не удалось открыть файл '$path': $!\n";
    my @lines = <$in>;
    close $in or die "Не удалось закрыть входной файл: $!\n";
    return analyze_lines(\@lines);
}

sub mean {
    my ($numbers) = @_;
    my $sum = 0;
    $sum += $_ for @$numbers;
    return $sum / @$numbers;
}

sub format_report {
    my ($data) = @_;
    my @output;
    push @output, 'ОТЧЁТ ПО ОЦЕНКАМ', '============================';
    push @output, 'Корректных записей: ' . $data->{valid};
    push @output, 'Ошибочных строк: ' . scalar(@{$data->{errors}});
    push @output, 'Студентов: ' . scalar(keys %{$data->{students}});
    push @output, sprintf('Общий средний балл: %.2f', $data->{valid} ? $data->{sum} / $data->{valid} : 0);
    push @output, '', 'СРЕДНИЕ ОЦЕНКИ ПО СТУДЕНТАМ';
    for my $name (sort keys %{$data->{students}}) {
        my $marks = $data->{students}{$name};
        push @output, sprintf('%s: средняя %.2f; оценок: %d', $name, mean($marks), scalar(@$marks));
    }
    push @output, '', 'СРЕДНИЕ ОЦЕНКИ ПО ПРЕДМЕТАМ';
    for my $subject (sort keys %{$data->{subjects}}) {
        my $marks = $data->{subjects}{$subject};
        push @output, sprintf('%s: средняя %.2f; оценок: %d', $subject, mean($marks), scalar(@$marks));
    }
    push @output, '', 'РАСПРЕДЕЛЕНИЕ ОЦЕНОК';
    for my $grade (2 .. 5) {
        push @output, "$grade: " . ($data->{distribution}{$grade} // 0);
    }
    push @output, '', 'НЕКОРРЕКТНЫЕ СТРОКИ';
    if (@{$data->{errors}}) {
        for my $error (@{$data->{errors}}) {
            push @output, "Строка $error->{line}: $error->{message}";
        }
    } else {
        push @output, 'Ошибок нет';
    }
    return join("\n", @output) . "\n";
}

sub save_report {
    my ($path, $report) = @_;
    open my $out, '>:encoding(UTF-8)', $path
        or die "Не удалось записать файл '$path': $!\n";
    print {$out} $report or die "Ошибка записи в '$path': $!\n";
    close $out or die "Не удалось закрыть отчёт '$path': $!\n";
    return 1;
}

1;

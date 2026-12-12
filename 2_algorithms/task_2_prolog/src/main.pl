:- use_module('crossword.pl').
:- use_module(library(filesex)).

:- initialization(main, main).

main :-
    current_prolog_flag(argv, Args),
    catch(run(Args), Error,
          ( print_message(error, Error), halt(1) )),
    halt(0).

run([InputPath, OutputPath]) :-
    load_puzzle(InputPath, Puzzle),
    file_directory_name(OutputPath, Directory),
    make_directory_path(Directory),
    ( once(solve_puzzle(Puzzle, Assignments, GridLines)) ->
        show_solution(user_output, Assignments, GridLines),
        setup_call_cleanup(
            open(OutputPath, write, Stream, [encoding(utf8)]),
            show_solution(Stream, Assignments, GridLines),
            close(Stream))
    ; writeln('Решения нет.'),
      setup_call_cleanup(
          open(OutputPath, write, Stream, [encoding(utf8)]),
          writeln(Stream, 'Решения нет.'),
          close(Stream)) ),
    format('Отчёт сохранён: ~w~n', [OutputPath]).
run(_) :-
    writeln(user_error,
        'Запуск: swipl -q -s src/main.pl -- data/puzzle.pl output/solution.txt'),
    halt(2).

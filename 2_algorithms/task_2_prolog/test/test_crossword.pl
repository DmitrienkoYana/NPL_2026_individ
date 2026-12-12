:- use_module('../src/crossword.pl').
:- use_module(library(lists)).
:- begin_tests(crossword).

puzzle_file(Puzzle) :- load_puzzle('data/puzzle.pl', Puzzle).

solution(Assignments, Lines) :-
    puzzle_file(Puzzle),
    once(solve_puzzle(Puzzle, Assignments, Lines)).

test(read_puzzle) :-
    puzzle_file(puzzle(5, 5, _, _)).

test(six_slots) :-
    puzzle_file(puzzle(_, _, Slots, _)),
    length(Slots, 6).

test(six_candidates) :-
    puzzle_file(puzzle(_, _, _, Words)),
    length(Words, 6).

test(finds_solution) :-
    solution(_, _).

test(six_assignments) :-
    solution(Assignments, _),
    length(Assignments, 6).

test(no_reused_word) :-
    solution(Assignments, _),
    findall(Word, member(assignment(_, Word), Assignments), Words),
    sort(Words, Unique), length(Unique, 6).

test(all_candidates_used) :-
    puzzle_file(puzzle(_, _, _, CandidateWords)),
    solution(Assignments, _),
    findall(Word, member(assignment(_, Word), Assignments), Used),
    msort(CandidateWords, Sorted), msort(Used, Sorted).

test(grid_has_five_rows) :-
    solution(_, Lines), length(Lines, 5).

test(grid_border) :-
    solution(_, [Top, _, _, _, Bottom]),
    Top == '#####', Bottom == '#####'.

test(first_across_word) :-
    solution(_, Lines), nth1(2, Lines, '#cat#').

test(second_across_word) :-
    solution(_, Lines), nth1(3, Lines, '#ore#').

test(third_across_word) :-
    solution(_, Lines), nth1(4, Lines, '#den#').

test(first_down_word) :-
    solution(Assignments, _), memberchk(assignment(d1, cod), Assignments).

test(second_down_word) :-
    solution(Assignments, _), memberchk(assignment(d2, are), Assignments).

test(third_down_word) :-
    solution(Assignments, _), memberchk(assignment(d3, ten), Assignments).

test(two_valid_solutions) :-
    puzzle_file(Puzzle),
    findall(Assignments, solve_puzzle(Puzzle, Assignments, _), All),
    length(All, 2).

test(no_solution, [fail]) :-
    load_puzzle('data/no_solution.pl', Puzzle),
    solve_puzzle(Puzzle, _, _).

test(bad_direction, [throws(error(domain_error(crossword_puzzle, _), _))]) :-
    validate_puzzle(puzzle(3, 3, [slot(a1, 1, 1, diagonal, 3)], [cat])).

test(slot_outside_grid, [throws(error(domain_error(crossword_puzzle, _), _))]) :-
    validate_puzzle(puzzle(3, 3, [slot(a1, 3, 2, across, 3)], [cat])).

test(duplicate_words, [throws(error(domain_error(crossword_puzzle, _), _))]) :-
    validate_puzzle(puzzle(3, 3, [slot(a1, 1, 1, across, 3)], [cat, cat])).

test(duplicate_ids, [throws(error(domain_error(crossword_puzzle, _), _))]) :-
    validate_puzzle(puzzle(3, 3,
        [slot(a1, 1, 1, across, 3), slot(a1, 2, 1, across, 3)], [cat, den])).

:- end_tests(crossword).

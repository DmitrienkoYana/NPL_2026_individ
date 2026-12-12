:- module(crossword,
    [ load_puzzle/2,
      validate_puzzle/1,
      solve_puzzle/3,
      show_solution/3
    ]).

:- use_module(library(lists)).
:- use_module(library(apply)).

% Read data as one Prolog term. Input is not executed as source code.
load_puzzle(Path, Puzzle) :-
    setup_call_cleanup(
        open(Path, read, Stream, [encoding(utf8)]),
        ( read_term(Stream, Puzzle, [syntax_errors(error)]),
          read_term(Stream, End, [syntax_errors(error)]) ),
        close(Stream)),
    ( End == end_of_file -> true
    ; throw(error(domain_error(single_puzzle_term, Path), _)) ),
    validate_puzzle(Puzzle).

% A puzzle contains grid size, positions, and candidate words.
validate_puzzle(Puzzle) :-
    ( valid_puzzle(Puzzle) -> true
    ; throw(error(domain_error(crossword_puzzle, Puzzle), _)) ).

valid_puzzle(Puzzle) :-
    ground(Puzzle),
    Puzzle = puzzle(Height, Width, Slots, Words),
    integer(Height), between(1, 20, Height),
    integer(Width), between(1, 20, Width),
    is_list(Slots), Slots \= [],
    is_list(Words),
    length(Slots, SlotCount),
    length(Words, WordCount),
    WordCount >= SlotCount,
    maplist(valid_slot(Height, Width), Slots),
    findall(Id, member(slot(Id, _, _, _, _), Slots), Ids),
    sort(Ids, UniqueIds),
    length(UniqueIds, SlotCount),
    maplist(valid_word, Words),
    sort(Words, UniqueWords),
    length(UniqueWords, WordCount).

valid_slot(Height, Width, slot(Id, Row, Column, Direction, Length)) :-
    atom(Id),
    integer(Row), Row >= 1,
    integer(Column), Column >= 1,
    integer(Length), Length >= 2,
    memberchk(Direction, [across, down]),
    ( Direction == across ->
        Row =< Height, LastColumn is Column + Length - 1,
        LastColumn =< Width
    ; Column =< Width, LastRow is Row + Length - 1,
      LastRow =< Height ).

valid_word(Word) :-
    atom(Word),
    atom_chars(Word, Letters),
    Letters \= [],
    forall(member(Letter, Letters), ascii_lowercase(Letter)).

ascii_lowercase(Letter) :-
    char_code(Letter, Code), Code >= 97, Code =< 122.

% A position is a list of grid coordinates ordered along a slot.
slot_positions(slot(_, Row, Column, Direction, Length), Positions) :-
    Last is Length - 1,
    findall(position(R, C),
        ( between(0, Last, Offset),
          ( Direction == across ->
              R = Row, C is Column + Offset
          ; R is Row + Offset, C = Column ) ),
        Positions).

% Backtracking tries an unused word and checks crossing letters.
fill_slots([], _, Cells, [], Cells).
fill_slots([Slot|OtherSlots], Words, Cells0,
           [assignment(Id, Word)|Assignments], CellsFinal) :-
    Slot = slot(Id, _, _, _, Length),
    select(Word, Words, RemainingWords),
    atom_length(Word, Length),
    slot_positions(Slot, Positions),
    atom_chars(Word, Letters),
    place_letters(Positions, Letters, Cells0, Cells1),
    fill_slots(OtherSlots, RemainingWords, Cells1,
               Assignments, CellsFinal).

place_letters([], [], Cells, Cells).
place_letters([position(Row, Column)|Positions], [Letter|Letters],
              Cells0, CellsFinal) :-
    ( memberchk(cell(Row, Column, Existing), Cells0) ->
        Existing = Letter,
        Cells1 = Cells0
    ; Cells1 = [cell(Row, Column, Letter)|Cells0] ),
    place_letters(Positions, Letters, Cells1, CellsFinal).

% This predicate may produce multiple solutions on backtracking.
solve_puzzle(Puzzle, Assignments, GridLines) :-
    validate_puzzle(Puzzle),
    Puzzle = puzzle(Height, Width, Slots, Words),
    fill_slots(Slots, Words, [], Assignments, Cells),
    grid_lines(Height, Width, Cells, GridLines).

grid_lines(Height, Width, Cells, GridLines) :-
    findall(Line,
        ( between(1, Height, Row),
          findall(Letter,
              ( between(1, Width, Column),
                ( memberchk(cell(Row, Column, Found), Cells) ->
                    Letter = Found
                ; Letter = '#' ) ),
              Letters),
          atom_chars(Line, Letters) ),
        GridLines).

show_solution(Stream, Assignments, GridLines) :-
    format(Stream, 'Решение найдено.~n~nПозиции и слова:~n', []),
    forall(member(assignment(Id, Word), Assignments),
           format(Stream, '  ~w = ~w~n', [Id, Word])),
    format(Stream, '~nСетка (# = пустая клетка):~n', []),
    forall(member(Line, GridLines), format(Stream, '~a~n', [Line])).

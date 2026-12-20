#!/usr/bin/env escript
%%! -noshell
-mode(compile).
main(_) ->
    {ok, recurrence, Bin} = compile:file("src/recurrence.erl", [binary, report_errors]),
    {module, recurrence} = code:load_binary(recurrence, "src/recurrence.erl", Bin),
    Cases = [
        {"control_before_first", {ok,"2026-01-10"}, recurrence:next_date("2026-01-10","7","2026-01-01")},
        {"same_day", {ok,"2026-01-10"}, recurrence:next_date("2026-01-10","7","2026-01-10")},
        {"exact_cycle", {ok,"2026-01-24"}, recurrence:next_date("2026-01-10","7","2026-01-24")},
        {"between_cycles", {ok,"2026-01-24"}, recurrence:next_date("2026-01-10","7","2026-01-22")},
        {"leap_day", {ok,"2024-03-01"}, recurrence:next_date("2024-02-28","2","2024-02-29")},
        {"invalid_day", {error,invalid_date}, recurrence:next_date("2026-02-30","7","2026-03-10")},
        {"bad_period", {error,invalid_period}, recurrence:next_date("2026-01-01","0","2026-01-10")},
        {"negative_period", {error,invalid_period}, recurrence:next_date("2026-01-01","-1","2026-01-10")},
        {"invalid_control", {error,invalid_date}, recurrence:next_date("2026-01-01","7","foo")},
        {"protocol", "OK 2026-01-24", recurrence:process("NEXT 2026-01-10 7 2026-01-22")},
        {"bad_command", "ERR usage_NEXT_first_period_control", recurrence:process("HELLO")}
    ],
    lists:foreach(fun({Name, Want, Got}) ->
        case Want =:= Got of true -> io:format("OK ~s~n", [Name]);
            false -> io:format("FAIL ~s expected ~p got ~p~n", [Name,Want,Got]), halt(1) end
    end, Cases),
    io:format("TOTAL: ~p/~p passed~n", [length(Cases),length(Cases)]).

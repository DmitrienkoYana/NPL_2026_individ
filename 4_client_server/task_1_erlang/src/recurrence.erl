-module(recurrence).
-export([next_date/3, process/1]).

parse_date(Text) ->
    case re:run(Text, "^[0-9]{4}-[0-9]{2}-[0-9]{2}$", [{capture,none}]) of
        match ->
            [YS, MS, DS] = string:split(Text, "-", all),
            Y = list_to_integer(YS), M = list_to_integer(MS), D = list_to_integer(DS),
            case calendar:valid_date({Y,M,D}) andalso Y >= 1 of
                true -> {ok, {Y,M,D}};
                false -> {error, invalid_date}
            end;
        nomatch -> {error, invalid_date}
    end.

parse_period(Text) ->
    case re:run(Text, "^[0-9]+$", [{capture,none}]) of
        match ->
            Value = list_to_integer(Text),
            case Value > 0 andalso Value =< 1000000 of
                true -> {ok, Value};
                false -> {error, invalid_period}
            end;
        nomatch -> {error, invalid_period}
    end.

format_date({Y,M,D}) -> lists:flatten(io_lib:format("~4..0B-~2..0B-~2..0B", [Y,M,D])).

next_date(First, Period, Control) ->
    case {parse_date(First), parse_period(Period), parse_date(Control)} of
        {{ok, A}, {ok, P}, {ok, B}} ->
            Start = calendar:date_to_gregorian_days(A),
            Target = calendar:date_to_gregorian_days(B),
            Steps = if Target =< Start -> 0;
                       true -> (Target - Start + P - 1) div P end,
            Day = Start + Steps * P,
            %% Gregorian calendar valid through year 9999 for textual YYYY format.
            {YY,_,_} = calendar:gregorian_days_to_date(Day),
            if YY > 9999 -> {error, date_out_of_range};
               true -> {ok, format_date(calendar:gregorian_days_to_date(Day))} end;
        {{error, E}, _, _} -> {error, E};
        {_, {error, E}, _} -> {error, E};
        {_, _, {error, E}} -> {error, E}
    end.

process(Line) ->
    case string:tokens(string:trim(Line), " \t") of
        ["NEXT", First, Period, Control] ->
            case next_date(First, Period, Control) of
                {ok, Date} -> "OK " ++ Date;
                {error, Reason} -> "ERR " ++ atom_to_list(Reason)
            end;
        _ -> "ERR usage_NEXT_first_period_control"
    end.

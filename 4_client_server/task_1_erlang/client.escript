#!/usr/bin/env escript
%%! -noshell
-mode(compile).
main([Host, PortText, First, Period, Control]) ->
    try
        Port = list_to_integer(PortText),
        {ok, Socket} = gen_tcp:connect(Host, Port, [binary, {packet,line}, {active,false}], 3000),
        ok = gen_tcp:send(Socket, ["NEXT ", First, " ", Period, " ", Control, "\n"]),
        {ok, Reply} = gen_tcp:recv(Socket, 0, 3000),
        io:format("~s", [Reply]),
        gen_tcp:close(Socket)
    catch _:Reason -> io:format(standard_error, "Connection error: ~p~n", [Reason]), halt(1) end;
main(_) -> io:format("Usage: escript client.escript HOST PORT FIRST_DATE PERIOD_DAYS CONTROL_DATE~n"), halt(2).

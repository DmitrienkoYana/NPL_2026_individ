#!/usr/bin/env escript
%%! -noshell
-mode(compile).
main(Args) ->
    case Args of
        [PortText] ->
            case catch list_to_integer(PortText) of
                Port when is_integer(Port), Port > 0, Port =< 65535 ->
                    {ok, recurrence, Binary} = compile:file("src/recurrence.erl", [binary, report_errors]),
                    {module, recurrence} = code:load_binary(recurrence, "src/recurrence.erl", Binary),
                    {ok, Listener} = gen_tcp:listen(Port, [binary, {packet, line}, {active, false}, {reuseaddr, true}]),
                    io:format("Erlang recurrence server on port ~p~n", [Port]),
                    accept_loop(Listener);
                _ -> io:format(standard_error, "Usage: escript server.escript PORT~n", []), halt(2)
            end;
        _ -> io:format(standard_error, "Usage: escript server.escript PORT~n", []), halt(2)
    end.
accept_loop(Listener) ->
    case gen_tcp:accept(Listener) of
        {ok, Socket} ->
            %% Passive sockets: a worker owns each accepted connection.
            Worker = spawn(fun() -> receive start -> handle(Socket) end end),
            ok = gen_tcp:controlling_process(Socket, Worker),
            Worker ! start,
            accept_loop(Listener);
        {error, Reason} -> io:format("Accept error: ~p~n", [Reason])
    end.
handle(Socket) ->
    case gen_tcp:recv(Socket, 0, 30000) of
        {ok, Line} ->
            Reply = recurrence:process(binary_to_list(Line)),
            gen_tcp:send(Socket, [Reply, "\n"]),
            handle(Socket);
        {error, _} -> gen_tcp:close(Socket)
    end.

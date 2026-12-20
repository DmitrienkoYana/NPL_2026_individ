case System.argv() do
  [host, port_text | words] when words != [] ->
    case Integer.parse(port_text) do
      {port, ""} when port > 0 and port <= 65_535 ->
        case :gen_tcp.connect(String.to_charlist(host), port, [:binary, packet: :line, active: false], 3_000) do
          {:ok, socket} ->
            :ok = :gen_tcp.send(socket, Enum.join(words, " ") <> "\n")
            read_reply = fn read_reply ->
              case :gen_tcp.recv(socket, 0, 3_000) do
                {:ok, line} ->
                  IO.write(line)
                  if String.starts_with?(line, "CLIENTS ") or
                       (not String.starts_with?(line, "OK ") and not String.starts_with?(line, "ERR ") and String.trim(line) != "END") do
                    read_reply.(read_reply)
                  end
                {:error, reason} -> IO.puts(:stderr, "Receive error: #{inspect(reason)}")
              end
            end
            read_reply.(read_reply)
            :gen_tcp.close(socket)
          {:error, reason} -> IO.puts(:stderr, "Connection error: #{inspect(reason)}"); System.halt(1)
        end
      _ -> IO.puts(:stderr, "Invalid port"); System.halt(2)
    end
  _ -> IO.puts("Usage: elixir client.exs HOST PORT REGISTER|HEARTBEAT ID  or STATUS"); System.halt(2)
end

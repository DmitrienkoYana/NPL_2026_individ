Code.require_file("src/tracker.exs")

defmodule HeartbeatServer do
  def run(port, timeout_ms) do
    {:ok, _pid} = Tracker.start_link(timeout_ms)
    {:ok, listener} = :gen_tcp.listen(port, [:binary, packet: :line, active: false, reuseaddr: true])
    IO.puts("Elixir heartbeat TCP server port=#{port} timeout_ms=#{timeout_ms}")
    accept_loop(listener)
  end

  defp accept_loop(listener) do
    {:ok, socket} = :gen_tcp.accept(listener)
    worker = spawn(fn ->
      receive do
        :start -> serve(socket)
      end
    end)
    :ok = :gen_tcp.controlling_process(socket, worker)
    send(worker, :start)
    accept_loop(listener)
  end

  defp serve(socket) do
    case :gen_tcp.recv(socket, 0, 30_000) do
      {:ok, line} ->
        :ok = :gen_tcp.send(socket, Tracker.command(line))
        serve(socket)
      _ -> :gen_tcp.close(socket)
    end
  end
end

case System.argv() do
  [port_text, timeout_text] ->
    with {port, ""} <- Integer.parse(port_text),
         {timeout, ""} <- Integer.parse(timeout_text),
         true <- port > 0 and port <= 65_535 and timeout > 0 do
      HeartbeatServer.run(port, timeout)
    else
      _ -> IO.puts(:stderr, "Usage: elixir server.exs PORT TIMEOUT_MS"); System.halt(2)
    end
  _ -> IO.puts(:stderr, "Usage: elixir server.exs PORT TIMEOUT_MS"); System.halt(2)
end

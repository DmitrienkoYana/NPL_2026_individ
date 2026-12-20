defmodule Tracker do
  @moduledoc "Pure heartbeat state operations and the single-owner OTP server."
  use GenServer

  def start_link(timeout_ms) when is_integer(timeout_ms) and timeout_ms > 0 do
    GenServer.start_link(__MODULE__, timeout_ms, name: __MODULE__)
  end

  @impl true
  def init(timeout_ms), do: {:ok, %{timeout_ms: timeout_ms, clients: %{}}}

  def valid_id?(id), do: is_binary(id) and Regex.match?(~r/\A[A-Za-z0-9_-]{1,32}\z/, id)

  # Entries hold both monotonic time for reliable status checks and Unix time for display.
  def touch(state, id, now_ms, unix_seconds) do
    %{state | clients: Map.put(state.clients, id, {now_ms, unix_seconds})}
  end

  def status(state, now_ms) do
    state.clients
    |> Enum.map(fn {id, {last_ms, unix_time}} ->
      status = if now_ms - last_ms <= state.timeout_ms, do: "active", else: "inactive"
      {id, unix_time, status}
    end)
    |> Enum.sort_by(&elem(&1, 0))
  end

  def heartbeat(id) do
    GenServer.call(__MODULE__, {:beat, id})
  end

  def snapshot do
    GenServer.call(__MODULE__, :status)
  end

  @impl true
  def handle_call({:beat, id}, _from, state) do
    if valid_id?(id) do
      now = System.monotonic_time(:millisecond)
      unix = System.system_time(:second)
      {:reply, {:ok, id}, touch(state, id, now, unix)}
    else
      {:reply, {:error, :invalid_id}, state}
    end
  end

  @impl true
  def handle_call(:status, _from, state) do
    {:reply, status(state, System.monotonic_time(:millisecond)), state}
  end

  def command(line) do
    case String.split(String.trim(line)) do
      [cmd, id] when cmd in ["REGISTER", "HEARTBEAT"] ->
        case heartbeat(id) do
          {:ok, id} -> "OK #{id}\n"
          _ -> "ERR invalid_id\n"
        end

      ["STATUS"] ->
        rows = snapshot()
        header = "CLIENTS #{length(rows)}\n"
        body = Enum.map_join(rows, "", fn {id, time, state} -> "#{id} #{time} #{state}\n" end)
        header <> body <> "END\n"

      _ -> "ERR unknown_command\n"
    end
  end
end

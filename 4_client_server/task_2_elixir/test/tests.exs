Code.require_file("src/tracker.exs")
ExUnit.start()

defmodule TrackerTest do
  use ExUnit.Case

  test "state starts empty" do
    assert Tracker.status(%{timeout_ms: 500, clients: %{}}, 1000) == []
  end

  test "new client active at threshold" do
    s = Tracker.touch(%{timeout_ms: 500, clients: %{}}, "ana", 1000, 1730000000)
    assert Tracker.status(s, 1500) == [{"ana", 1730000000, "active"}]
  end

  test "inactive after threshold" do
    s = Tracker.touch(%{timeout_ms: 500, clients: %{}}, "ana", 1000, 42)
    assert Tracker.status(s, 1501) == [{"ana", 42, "inactive"}]
  end

  test "heartbeat updates time" do
    s = Tracker.touch(%{timeout_ms: 500, clients: %{}}, "ana", 1000, 42)
    s = Tracker.touch(s, "ana", 1800, 43)
    assert Tracker.status(s, 1900) == [{"ana", 43, "active"}]
  end

  test "clients sorted by identifier" do
    s = %{timeout_ms: 100, clients: %{}}
    s = Tracker.touch(s, "z", 1, 1)
    s = Tracker.touch(s, "a", 1, 1)
    assert Enum.map(Tracker.status(s, 1), &elem(&1, 0)) == ["a", "z"]
  end

  test "reject bad id" do
    refute Tracker.valid_id?("a b")
    refute Tracker.valid_id?("")
    refute Tracker.valid_id?(String.duplicate("a", 33))
  end

  test "accept valid id" do
    assert Tracker.valid_id?("client_42")
  end

  test "only one entry per identifier" do
    s = %{timeout_ms: 100, clients: %{}}
    s = Tracker.touch(s, "a", 100, 100)
    s = Tracker.touch(s, "a", 200, 200)
    assert map_size(s.clients) == 1
  end
end

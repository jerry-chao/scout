---
name: backend-patterns
description: Backend architecture patterns for Elixir/Phoenix applications. Covers context design, Ecto query optimization, GenServer patterns, caching strategies, background jobs, error handling, and API design.
---

# Backend Development Patterns for Elixir/Phoenix

Backend architecture patterns and best practices for scalable Phoenix applications.

## When to Activate

- Designing new contexts or domain boundaries
- Optimizing Ecto queries (N+1, indexing, preloading)
- Implementing GenServer or background processing
- Adding caching layers
- Structuring error handling
- Building API endpoints
- Working with PubSub or real-time features

## Context Design Patterns

### Bounded Context Structure
```elixir
# Each context is a public API for a domain
defmodule Station.Devices do
  @moduledoc "The Devices context — public API for device management."

  alias Station.Devices.Device
  alias Station.Repo
  import Ecto.Query

  def list_devices(%Scope{user: user}) do
    Device
    |> where(user_id: ^user.id)
    |> order_by(desc: :inserted_at)
    |> Repo.all()
  end

  def get_device!(id), do: Repo.get!(Device, id)

  def create_device(%Scope{user: user}, attrs) do
    %Device{user_id: user.id}
    |> Device.changeset(attrs)
    |> Repo.insert()
  end

  def update_device(%Device{} = device, attrs) do
    device
    |> Device.changeset(attrs)
    |> Repo.update()
  end

  def delete_device(%Device{} = device) do
    Repo.delete(device)
  end

  def change_device(%Device{} = device, attrs \\ %{}) do
    Device.changeset(device, attrs)
  end
end
```

### Context Boundaries
- Each context owns its schemas and is the only module that queries them directly
- Cross-context communication goes through public functions, not direct Repo access
- Keep contexts focused — split when they grow beyond 300 lines

## Ecto Query Patterns

### Preloading Associations
```elixir
# GOOD: Preload in the query
def list_devices_with_readings(%Scope{user: user}) do
  Device
  |> where(user_id: ^user.id)
  |> preload(:latest_readings)
  |> Repo.all()
end

# BAD: N+1 — loading readings per device in template
devices = Repo.all(Device)
# then in template: device.readings triggers N queries
```

### Select Only Needed Columns
```elixir
# GOOD: Select specific fields
Device
|> where(user_id: ^user_id)
|> select([d], %{id: d.id, name: d.name, status: d.status})
|> Repo.all()

# BAD: Loading everything
Repo.all(Device)
```

### Composable Queries
```elixir
defmodule Station.Devices.DeviceQuery do
  import Ecto.Query

  def base, do: from(d in Device)

  def for_user(query, user_id) do
    where(query, user_id: ^user_id)
  end

  def active(query) do
    where(query, [d], d.status == :active)
  end

  def with_readings(query) do
    preload(query, :readings)
  end

  def ordered(query) do
    order_by(query, [d], desc: d.inserted_at)
  end
end

# Usage: composable pipeline
DeviceQuery.base()
|> DeviceQuery.for_user(user.id)
|> DeviceQuery.active()
|> DeviceQuery.with_readings()
|> DeviceQuery.ordered()
|> Repo.all()
```

### Pagination
```elixir
def list_devices(scope, opts \\ []) do
  page = Keyword.get(opts, :page, 1)
  per_page = Keyword.get(opts, :per_page, 20)

  Device
  |> where(user_id: ^scope.user.id)
  |> order_by(desc: :inserted_at)
  |> offset(^((page - 1) * per_page))
  |> limit(^per_page)
  |> Repo.all()
end
```

## GenServer Patterns

### Stateful Process
```elixir
defmodule Station.DeviceMonitor do
  use GenServer

  def start_link(opts) do
    name = Keyword.fetch!(opts, :name)
    GenServer.start_link(__MODULE__, opts, name: name)
  end

  @impl true
  def init(opts) do
    device_id = Keyword.fetch!(opts, :device_id)
    schedule_check()
    {:ok, %{device_id: device_id, last_check: nil}}
  end

  @impl true
  def handle_info(:check, state) do
    # Perform health check
    result = check_device(state.device_id)
    schedule_check()
    {:noreply, %{state | last_check: result}}
  end

  defp schedule_check do
    Process.send_after(self(), :check, :timer.minutes(5))
  end

  defp check_device(device_id) do
    # Implementation
  end
end
```

### DynamicSupervisor for Spawning Workers
```elixir
# In application.ex
children = [
  {DynamicSupervisor, name: Station.DeviceSupervisor, strategy: :one_for_one}
]

# Spawning a worker
DynamicSupervisor.start_child(Station.DeviceSupervisor, {
  Station.DeviceMonitor,
  name: via_tuple(device_id), device_id: device_id
})

defp via_tuple(device_id) do
  {:via, Registry, {Station.DeviceRegistry, device_id}}
end
```

## PubSub Patterns

### Broadcasting Updates
```elixir
# In context
def update_device(%Device{} = device, attrs) do
  device
  |> Device.changeset(attrs)
  |> Repo.update()
  |> tap(fn
    {:ok, device} ->
      Phoenix.PubSub.broadcast(Station.PubSub, "devices:#{device.id}", {:device_updated, device})
    _ -> :ok
  end)
end

# In LiveView
@impl true
def mount(%{"id" => id}, _session, socket) do
  if connected?(socket) do
    Phoenix.PubSub.subscribe(Station.PubSub, "devices:#{id}")
  end
  device = Devices.get_device!(id)
  {:ok, assign(socket, device: device)}
end

@impl true
def handle_info({:device_updated, device}, socket) do
  {:noreply, assign(socket, device: device)}
end
```

## Error Handling Patterns

### Context Error Handling
```elixir
# Return tagged tuples for expected errors
def create_device(scope, attrs) do
  case validate_device_limit(scope) do
    :ok ->
      %Device{user_id: scope.user.id}
      |> Device.changeset(attrs)
      |> Repo.insert()
    {:error, reason} ->
      {:error, reason}
  end
end

# Use bang (!) functions for unexpected missing data
def get_device!(id), do: Repo.get!(Device, id)
```

### Retry with Backoff
```elixir
def fetch_with_retry(fun, max_retries \\ 3) do
  Enum.reduce_while(0..(max_retries - 1), nil, fn attempt, _acc ->
    case fun.() do
      {:ok, result} -> {:halt, {:ok, result}}
      {:error, reason} ->
        if attempt < max_retries - 1 do
          Process.sleep(trunc(:math.pow(2, attempt) * 1000))
          {:cont, {:error, reason}}
        else
          {:halt, {:error, reason}}
        end
    end
  end)
end
```

## HTTP Client Patterns (Req)

### Using Req for External APIs
```elixir
# GOOD: Use Req (already included)
def fetch_api_data(endpoint) do
  case Req.get(endpoint, receive_timeout: 15_000) do
    {:ok, %Req.Response{status: 200, body: body}} ->
      {:ok, body}
    {:ok, %Req.Response{status: status}} ->
      {:error, "HTTP #{status}"}
    {:error, reason} ->
      {:error, reason}
  end
end

# BAD: Don't use HTTPoison, Tesla, or :httpc
```

## Caching Patterns

### ETS-Based Cache
```elixir
defmodule Station.Cache do
  use GenServer

  @table :station_cache
  @default_ttl :timer.minutes(5)

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, [], name: __MODULE__)
  end

  def get(key) do
    case :ets.lookup(@table, key) do
      [{^key, value, expires_at}] ->
        if System.monotonic_time(:millisecond) < expires_at do
          {:ok, value}
        else
          :ets.delete(@table, key)
          :miss
        end
      [] -> :miss
    end
  end

  def put(key, value, ttl \\ @default_ttl) do
    expires_at = System.monotonic_time(:millisecond) + ttl
    :ets.insert(@table, {key, value, expires_at})
    :ok
  end

  @impl true
  def init(_) do
    :ets.new(@table, [:named_table, :public, read_concurrency: true])
    {:ok, %{}}
  end
end
```

## Background Job Patterns

### Task.async_stream for Concurrent Work
```elixir
# GOOD: Process collection concurrently with back-pressure
devices
|> Task.async_stream(
  fn device -> sync_device_data(device) end,
  max_concurrency: 10,
  timeout: :infinity
)
|> Enum.to_list()
```

### Oban for Persistent Jobs (if available)
```elixir
defmodule Station.Workers.DeviceSyncWorker do
  use Oban.Worker, queue: :sync, max_attempts: 3

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"device_id" => device_id}}) do
    device = Station.Devices.get_device!(device_id)
    Station.Devices.sync_data(device)
  end
end
```

**Remember**: Choose patterns that fit your complexity level. Start simple, add layers as needed.

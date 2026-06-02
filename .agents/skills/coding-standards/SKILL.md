---
name: coding-standards
description: Baseline Elixir/Phoenix coding conventions for naming, readability, immutability, pattern matching, and code quality review. Enforces clean, idiomatic Elixir patterns.
---

# Coding Standards & Best Practices for Elixir/Phoenix

Baseline coding conventions for Elixir and Phoenix applications.

## When to Activate

- Starting a new module, context, or LiveView
- Reviewing code for quality and maintainability
- Refactoring existing code to follow conventions
- Enforcing naming, formatting, or structural consistency
- Onboarding new contributors

## Code Quality Principles

### 1. Readability First
- Code is read more than written
- Clear module, function, and variable names
- Self-documenting code preferred over comments
- Consistent formatting via `mix format`

### 2. KISS (Keep It Simple)
- Simplest solution that works
- Avoid over-engineering
- No premature optimization
- Easy to understand > clever code

### 3. DRY (Don't Repeat Yourself)
- Extract common logic into shared functions
- Create reusable components and helpers
- Share utilities across contexts
- Avoid copy-paste programming

### 4. YAGNI (You Aren't Gonna Need It)
- Don't build features before they're needed
- Avoid speculative generality
- Add complexity only when required

## Elixir Standards

### Module Naming
```elixir
# GOOD: Clear, descriptive module names
defmodule StationWeb.DeviceLive.Index do
end

defmodule Station.Devices do
  # Context module
end

# BAD: Unclear or too generic
defmodule StationWeb.DLI do
end
```

### Function Naming
```elixir
# GOOD: Verb-noun pattern, predicate functions end with ?
def list_devices(scope), do: ...
def get_device!(id), do: ...
def create_device(attrs), do: ...
def active?(device), do: ...

# BAD: Unclear names, is_ prefix for non-guards
def devices(s), do: ...
def is_active(d), do: ...
```

### Pattern Matching
```elixir
# GOOD: Use pattern matching for control flow
def handle_event("save", %{"device" => params}, socket) do
  case Devices.create_device(params) do
    {:ok, device} ->
      {:noreply, push_navigate(socket, to: ~p"/devices/#{device}")}
    {:error, %Ecto.Changeset{} = changeset} ->
      {:noreply, assign(socket, form: to_form(changeset))}
  end
end

# BAD: Nested conditionals instead of pattern matching
def handle_event("save", params, socket) do
  result = Devices.create_device(params["device"])
  if elem(result, 0) == :ok do
    # ...
  else
    # ...
  end
end
```

### Pipeline Operator
```elixir
# GOOD: Clear data transformation pipeline
devices
|> Enum.filter(&active?/1)
|> Enum.sort_by(& &1.name)
|> Enum.map(&format_device/1)

# BAD: Nested function calls
Enum.map(Enum.sort_by(Enum.filter(devices, &active?/1), & &1.name), &format_device/1)
```

### Immutability & Rebinding
```elixir
# GOOD: Rebind from block expressions
socket =
  if connected?(socket) do
    assign(socket, :val, val)
  else
    socket
  end

# BAD: Rebinding inside block (result is lost)
if connected?(socket) do
  socket = assign(socket, :val, val)
end
```

### Error Handling
```elixir
# GOOD: Use with for complex validations
with {:ok, user} <- Accounts.get_user(id),
     {:ok, device} <- Devices.get_device(device_id),
     :ok <- Authorizer.authorize(user, :view, device) do
  {:ok, device}
else
  {:error, :not_found} -> {:error, :not_found}
  {:error, :unauthorized} -> {:error, :forbidden}
end

# BAD: Deep nesting
case Accounts.get_user(id) do
  {:ok, user} ->
    case Devices.get_device(device_id) do
      {:ok, device} ->
        case Authorizer.authorize(user, :view, device) do
          :ok -> {:ok, device}
          _ -> {:error, :forbidden}
        end
      _ -> {:error, :not_found}
    end
  _ -> {:error, :not_found}
end
```

### Phoenix LiveView Standards
```elixir
# GOOD: Proper LiveView structure
defmodule StationWeb.DeviceLive.Index do
  use StationWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok, stream(socket, :devices, Devices.list_devices(socket.assigns.current_scope))}
  end

  @impl true
  def handle_params(params, _url, socket) do
    {:noreply, apply_action(socket, socket.assigns.live_action, params)}
  end

  @impl true
  def handle_event("delete", %{"id" => id}, socket) do
    device = Devices.get_device!(id)
    {:ok, _} = Devices.delete_device(device)
    {:noreply, stream_delete(socket, :devices, device)}
  end
end
```

### HEEx Template Standards
```heex
<%!-- GOOD: Use {expr} for attributes, @form[:field] for forms --%>
<div id={@id}>
  {@my_assign}
  <%= if @show_form do %>
    <.form for={@form} id="device-form" phx-submit="save">
      <.input field={@form[:name]} type="text" label="Name" />
    </.form>
  <% end %>
</div>

<%!-- GOOD: Conditional classes with list syntax --%>
<div class={[
  "px-4 py-2 rounded",
  @active && "bg-green-100",
  if(@error, do: "border-red-500", else: "border-gray-200")
]}>
```

### File Organization
```
lib/
├── station/                 # Business logic (contexts)
│   ├── accounts/           # User accounts context
│   │   ├── user.ex
│   │   └── scope.ex
│   ├── devices/            # Devices context
│   │   └── device.ex
│   ├── accounts.ex         # Accounts context API
│   └── devices.ex          # Devices context API
├── station_web/            # Web layer
│   ├── components/         # Reusable components
│   │   ├── core_components.ex
│   │   └── layouts.ex
│   ├── controllers/        # HTTP controllers
│   ├── live/               # LiveView modules
│   │   └── device_live/
│   │       ├── index.ex
│   │       ├── show.ex
│   │       └── form_component.ex
│   └── router.ex
test/
├── station/                # Context tests
├── station_web/            # Web layer tests
└── support/                # Test helpers
```

### Code Smell Detection

Watch for these anti-patterns:
1. **Large modules** (>300 lines) — Split into smaller contexts
2. **Deep nesting** (>3 levels) — Use `with`, pattern matching, early returns
3. **God contexts** — Split by responsibility
4. **Missing @impl true** — Always annotate callback implementations
5. **Raw maps instead of structs** — Use structs for domain entities
6. **String keys in internal code** — Use atoms for internal maps
7. **Missing preloads** — Always preload associations before template access

**Remember**: Idiomatic Elixir is clear, composable, and leverages pattern matching. When in doubt, `mix format` and follow the community style guide.

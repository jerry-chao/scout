---
name: tdd-workflow
description: Test-driven development workflow for Elixir/Phoenix using ExUnit. Enforces writing tests first, then implementation, with comprehensive coverage including context tests, LiveView tests, and integration tests.
---

# Test-Driven Development Workflow for Elixir/Phoenix

Ensures all development follows TDD principles with ExUnit.

## When to Activate

- Writing new features or functionality
- Fixing bugs or issues
- Refactoring existing code
- Adding API endpoints or LiveViews
- Creating new contexts or schemas

## Core Principles

### 1. Tests BEFORE Code
ALWAYS write tests first, then implement code to make tests pass.

### 2. Coverage Requirements
- All public context functions tested
- All LiveView events and mount scenarios tested
- Edge cases and error scenarios covered
- Boundary conditions verified

### 3. Test Types

#### Context Tests (Unit)
- Individual context functions
- Schema changesets and validations
- Business logic and scoping
- Error cases

#### LiveView Tests (Integration)
- Mount and render
- Event handling (phx-click, phx-submit, etc.)
- Navigation and URL changes
- Form validation and submission

#### Controller Tests
- HTTP request/response
- Authentication and authorization
- Redirects and error responses

## TDD Workflow Steps

### Step 1: Define the Behavior
```elixir
# What should happen?
# As a user, I want to create a device,
# so that I can monitor it in the system.
```

### Step 2: Write Failing Tests
```elixir
# test/station/devices_test.exs
defmodule Station.DevicesTest do
  use Station.DataCase

  alias Station.Devices

  describe "create_device/2" do
    test "creates device with valid data", %{scope: scope} do
      attrs = %{name: "Solar Panel A", type: "inverter"}
      assert {:ok, device} = Devices.create_device(scope, attrs)
      assert device.name == "Solar Panel A"
      assert device.type == "inverter"
    end

    test "returns error with invalid data", %{scope: scope} do
      assert {:error, %Ecto.Changeset{}} = Devices.create_device(scope, %{})
    end

    test "scopes device to current user", %{scope: scope} do
      {:ok, device} = Devices.create_device(scope, %{name: "Test"})
      assert device.user_id == scope.user.id
    end
  end
end
```

### Step 3: Run Tests (They Should Fail)
```bash
mix test test/station/devices_test.exs
# Tests should fail - not implemented yet
```

### Step 4: Implement Minimal Code
```elixir
# Write just enough to make tests pass
defmodule Station.Devices do
  def create_device(scope, attrs) do
    %Device{}
    |> Device.changeset(attrs)
    |> Ecto.Changeset.put_assoc(:user, scope.user)
    |> Repo.insert()
  end
end
```

### Step 5: Run Tests Again
```bash
mix test test/station/devices_test.exs
# Tests should now pass
```

### Step 6: Refactor
Improve code quality while keeping tests green.

### Step 7: Run Full Suite
```bash
mix test
# Verify nothing else broke
```

## Testing Patterns

### Context Test Pattern
```elixir
defmodule Station.DevicesTest do
  use Station.DataCase

  alias Station.Devices

  setup do
    user = user_fixture()
    scope = %Station.Accounts.Scope{user: user}
    %{scope: scope, user: user}
  end

  describe "list_devices/1" do
    test "returns devices for the given scope", %{scope: scope} do
      device = device_fixture(scope)
      assert Devices.list_devices(scope) == [device]
    end

    test "does not return other users' devices", %{scope: scope} do
      other_scope = %Station.Accounts.Scope{user: user_fixture()}
      _other_device = device_fixture(other_scope)
      assert Devices.list_devices(scope) == []
    end
  end
end
```

### LiveView Test Pattern
```elixir
defmodule StationWeb.DeviceLive.IndexTest do
  use StationWeb.ConnCase

  import Phoenix.LiveViewTest

  setup :register_and_log_in_user

  describe "Index" do
    test "lists all devices", %{conn: conn, scope: scope} do
      device = device_fixture(scope)
      {:ok, _view, html} = live(conn, ~p"/devices")
      assert html =~ device.name
    end

    test "deletes device", %{conn: conn, scope: scope} do
      device = device_fixture(scope)
      {:ok, view, _html} = live(conn, ~p"/devices")

      assert view
             |> element("#device-#{device.id} a", "Delete")
             |> render_click()

      refute has_element?(view, "#device-#{device.id}")
    end
  end
end
```

### Form Test Pattern
```elixir
test "creates new device", %{conn: conn} do
  {:ok, view, _html} = live(conn, ~p"/devices/new")

  assert view
         |> form("#device-form", device: %{name: ""})
         |> render_change() =~ "can&#39;t be blank"

  assert view
         |> form("#device-form", device: %{name: "New Device"})
         |> render_submit()

  assert_patch(view, ~p"/devices")
  assert render(view) =~ "New Device"
end
```

## Test File Organization
```
test/
├── station/                    # Context tests
│   ├── devices_test.exs
│   └── accounts_test.exs
├── station_web/
│   ├── controllers/            # Controller tests
│   ├── live/                   # LiveView tests
│   │   └── device_live_test.exs
│   └── plugs/                  # Plug tests
└── support/
    ├── conn_case.ex            # Web test helpers
    ├── data_case.ex            # Data test helpers
    └── fixtures/
        └── device_fixtures.ex  # Test data factories
```

## Common Testing Mistakes to Avoid

### BAD: Testing Implementation Details
```elixir
# Don't test internal state
assert socket.assigns.devices == [device]
```

### GOOD: Test User-Visible Behavior
```elixir
# Test what users see
assert has_element?(view, "#device-#{device.id}")
```

### BAD: Tests Depend on Each Other
```elixir
# First test creates data, second assumes it exists
```

### GOOD: Independent Tests
```elixir
# Each test sets up its own data via fixtures
```

## Running Tests

```bash
# Run all tests
mix test

# Run specific file
mix test test/station/devices_test.exs

# Run failed tests only
mix test --failed

# Run with coverage
mix test --cover

# Watch mode (if configured)
mix test.watch
```

## Best Practices

1. **Write tests first** — Always TDD
2. **One assertion per test** — Focus on single behavior
3. **Descriptive test names** — Explain what's tested
4. **Use fixtures** — Create test data helpers in `test/support/fixtures/`
5. **Test error paths** — Not just happy paths
6. **Use `assert_raise`** — For expected exceptions
7. **Use `has_element?`/`element`** — For LiveView assertions, not raw HTML
8. **Clean up after tests** — DataCase handles this with Sandbox
9. **Run `mix precommit`** — Before pushing

**Remember**: Tests are not optional. They enable confident refactoring and reliable deployments.

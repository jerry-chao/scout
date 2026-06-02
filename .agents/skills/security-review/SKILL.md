---
name: security-review
description: Security review checklist for Elixir/Phoenix applications. Covers authentication, authorization, input validation, SQL injection prevention, CSRF protection, secrets management, and Phoenix-specific security patterns.
---

# Security Review for Elixir/Phoenix

Comprehensive security review ensuring Phoenix applications follow security best practices.

## When to Activate

- Implementing authentication or authorization
- Handling user input or file uploads
- Creating new routes or API endpoints
- Working with secrets or credentials
- Integrating third-party APIs
- Reviewing code before deployment

## Security Checklist

### 1. Secrets Management

```elixir
# BAD: Hardcoded secrets
config :station, secret_key: "abc123hardcoded"

# GOOD: Environment variables via runtime config
# config/runtime.exs
config :station, StationWeb.Endpoint,
  secret_key_base: System.fetch_env!("SECRET_KEY_BASE")
```

Verification:
- [ ] No hardcoded API keys, tokens, or passwords
- [ ] All secrets in environment variables or runtime config
- [ ] `.env` files in `.gitignore`
- [ ] No secrets in git history
- [ ] Production secrets managed by deployment platform

### 2. Input Validation

```elixir
# GOOD: Ecto changeset validation
def changeset(device, attrs) do
  device
  |> cast(attrs, [:name, :type, :serial_number])
  |> validate_required([:name, :type])
  |> validate_length(:name, min: 1, max: 200)
  |> validate_inclusion(:type, ~w(inverter meter sensor))
  |> unique_constraint(:serial_number)
end

# BAD: Using user input directly without validation
def create_device(attrs) do
  %Device{}
  |> Ecto.Changeset.change(attrs)
  |> Repo.insert()
end
```

- [ ] All user inputs validated via Ecto changesets
- [ ] File uploads restricted (size, type, extension)
- [ ] Whitelist validation (not blacklist)
- [ ] Error messages don't leak sensitive info

### 3. SQL Injection Prevention

```elixir
# BAD: String interpolation in queries
query = "SELECT * FROM users WHERE email = '#{email}'"
Ecto.Adapters.SQL.query!(Repo, query)

# GOOD: Ecto query with parameterization
from(u in User, where: u.email == ^email) |> Repo.one()

# GOOD: If raw SQL needed, use parameters
Ecto.Adapters.SQL.query!(Repo, "SELECT * FROM users WHERE email = $1", [email])
```

- [ ] All queries use Ecto or parameterized queries
- [ ] No string interpolation in SQL
- [ ] No `fragment()` with user input without escaping

### 4. Authentication & Authorization

```elixir
# GOOD: Routes placed in correct scope
scope "/", StationWeb do
  pipe_through [:browser, :require_authenticated_user]

  live_session :authenticated,
    on_mount: [{StationWeb.UserAuth, :ensure_authenticated}] do
    live "/devices", DeviceLive.Index, :index
  end
end

# GOOD: Context functions use current_scope
def list_devices(%Scope{user: user}) do
  Device |> where(user_id: ^user.id) |> Repo.all()
end

# BAD: No scoping
def list_devices do
  Repo.all(Device)
end
```

- [ ] Routes in correct authentication scope
- [ ] Context functions always take `current_scope` as first arg
- [ ] Never use `@current_user` in templates (use `@current_scope.user`)
- [ ] Authorization checks before sensitive operations
- [ ] `user_id` not in `cast` calls (set programmatically)

### 5. CSRF Protection
Phoenix provides CSRF protection by default for forms. Verify:
- [ ] Forms use `<.form>` component (includes CSRF token)
- [ ] API endpoints have appropriate CSRF handling
- [ ] `plug :protect_from_forgery` in pipeline

### 6. Content Security
```elixir
# GOOD: Use Phoenix.HTML for safe output
{@safe_content}

# BAD: raw/1 with user content
{raw(@user_provided_html)}
```

- [ ] No `raw/1` or `Phoenix.HTML.raw/1` with user-provided content
- [ ] HEEx auto-escapes by default — don't bypass it
- [ ] CSP headers configured if needed

### 7. Rate Limiting
- [ ] Rate limiting on login/registration endpoints
- [ ] Rate limiting on expensive operations
- [ ] Rate limiting on API endpoints

### 8. Sensitive Data Exposure

```elixir
# BAD: Logging sensitive data
Logger.info("User login: #{inspect(user)}")

# GOOD: Log only necessary info
Logger.info("User login: user_id=#{user.id}")
```

- [ ] No passwords, tokens, or secrets in logs
- [ ] Error messages generic for users, detailed in server logs
- [ ] No stack traces exposed to users in production
- [ ] `Plug.Logger` doesn't log sensitive params

### 9. Dependency Security

```bash
# Check for known vulnerabilities
mix deps.audit
mix hex.audit

# Keep dependencies updated
mix deps.update --all
```

- [ ] Dependencies up to date
- [ ] No known vulnerabilities
- [ ] `mix.lock` committed

## Pre-Deployment Security Checklist

Before ANY production deployment:
- [ ] Secrets: All in env vars, none hardcoded
- [ ] Input validation: All inputs go through changesets
- [ ] SQL injection: All queries parameterized
- [ ] Auth: Routes in correct scopes
- [ ] CSRF: Protection enabled
- [ ] Logging: No sensitive data in logs
- [ ] Dependencies: Audited and up to date
- [ ] SSL: Enforced in production
- [ ] Error handling: No info leakage
- [ ] `mix precommit` passes clean

**Remember**: Security is not optional. One vulnerability can compromise the entire platform.

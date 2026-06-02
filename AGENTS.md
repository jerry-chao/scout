# Scout — Elixir/Phoenix Web Application

Scout is a real-time job monitoring platform. It crawls company career pages every 5 minutes, stores discovered jobs in PostgreSQL, and surfaces them through a Scoutify-inspired LiveView feed at `/jobs`.

- **OTP app**: `:scout`
- **Modules**: `Scout.*` (business logic), `ScoutWeb.*` (web layer), `Scout.Application`
- **Stack**: Phoenix 1.8, LiveView 1.1, Ecto + PostgreSQL, Tailwind CSS v4, Req (HTTP), LazyHTML (HTML parsing)

## Domain Model

### Contexts

| Context | Purpose |
| --- | --- |
| `Scout.Jobs` | Jobs and companies — the core data layer |
| `Scout.Accounts` | Session-based users and saved alert filters |
| `Scout.Crawler` | OTP supervision tree for automated scraping |
| `Scout.Matcher` | Pure logic for matching jobs against user filters |

### Schemas

**`Scout.Jobs.Job`** — a single job posting scraped from a company career page

| Field | Type | Notes |
| --- | --- | --- |
| `title` | string | required |
| `url` | string | direct link to the job posting |
| `company_id` | FK → Company | required |
| `location` | string | free-text from career page |
| `job_type` | string | `"full_time"` \| `"contract"` \| `"internship"` |
| `experience_level` | string | `"entry"` \| `"mid"` \| `"senior"` |
| `remote` | boolean | |
| `visa_sponsorship` | boolean | |
| `description` | text | may be nil if parser does not extract it |
| `external_id` | string | ATS job ID; unique per company |
| `discovered_at` | utc_datetime | when the crawler first found this job |

Unique constraint: `(company_id, external_id)` — used for upserts.

**`Scout.Jobs.Company`** — a monitored employer

| Field | Type | Notes |
| --- | --- | --- |
| `name` | string | unique |
| `careers_url` | string | the URL the crawler fetches |
| `ats_type` | string | `"greenhouse"` or `nil` (generic fallback) |
| `logo_url` | string | used in the jobs feed UI |

**`Scout.Accounts.User`** — identified by CSRF session token, no password

| Field | Type |
| --- | --- |
| `email` | string (unique) — derived from `"#{csrf_token}@scout.local"` |
| `name` | string |

**`Scout.Accounts.UserFilter`** — a saved job alert preset

| Field | Type |
| --- | --- |
| `name` | string |
| `roles` | `{:array, :string}` — matched via ilike against job title |
| `locations` | `{:array, :string}` — matched via ilike against job location |
| `job_types` | `{:array, :string}` |
| `experience_levels` | `{:array, :string}` |
| `remote_only` | boolean |
| `visa_sponsorship` | boolean |
| `active` | boolean |

### Context API

```elixir
# Scout.Jobs
Scout.Jobs.list_jobs(params)          # filterable, paginated, preloads :company
Scout.Jobs.count_jobs(params)         # count matching jobs for the filter state
Scout.Jobs.last_discovered_at()       # most recent discovered_at across all jobs
Scout.Jobs.upsert_job(attrs)          # insert-or-update by (company_id, external_id)
Scout.Jobs.list_companies()           # all companies

# Scout.Accounts
Scout.Accounts.get_or_create_user(attrs)         # session-based identity
Scout.Accounts.list_user_filters(user_id)
Scout.Accounts.create_user_filter(attrs)
Scout.Accounts.update_user_filter(filter, attrs)
Scout.Accounts.delete_user_filter(filter)
```

`list_jobs/1` filter keys: `:title` (ilike), `:location` (ilike), `:job_type`, `:experience_level`, `:remote` (bool), `:visa_sponsorship` (bool), `:per_page` (default 50), `:page` (default 1).

## Routes

All routes are **public** (no authentication required). Users are identified by their CSRF session token.

| Path | LiveView | Purpose |
| --- | --- | --- |
| `/` | `LandingLive` | Marketing hero, links to `/jobs` and `/filters` |
| `/jobs` | `JobsLive` | Real-time job feed, Scoutify-style UI |
| `/filters` | `FilterLive` | Create and list saved alert filters |
| `/dashboard` | `DashboardLive` | Stats overview and filter management |

## Data Flow

```
Company career pages (Greenhouse, generic)
  → Scout.Crawler.Scheduler  (GenServer, every 5 min)
  → Scout.CrawlTaskSupervisor (Task.Supervisor, one task per company)
  → Scout.Crawler.Scraper.scrape_company/1
      Req.get(company.careers_url)
      → LazyHTML.from_document/1
      → Scout.Crawler.Parsers.Greenhouse  (if ats_type == "greenhouse")
      → Scout.Crawler.Parsers.Generic     (fallback)
  → Phoenix.PubSub.broadcast(Scout.PubSub, "jobs", {:new_jobs, raw_job_maps})

PostgreSQL (seeded via priv/repo/seeds.exs)
  → Scout.Jobs.list_jobs/1
  → ScoutWeb.JobsLive  (stream(:jobs, ...))
```

> **Known gap**: The crawler currently broadcasts raw job maps via PubSub but does **not** persist them to the database via `upsert_job/1`. The database is populated via `seeds.exs`. To make the crawler persist jobs, call `Scout.Jobs.upsert_job/1` in `Scout.Crawler.Scheduler.crawl_all/0` before broadcasting.

## PubSub Conventions

| Topic | Message | Producer | Consumers |
| --- | --- | --- | --- |
| `"jobs"` | `{:new_jobs, [raw_job_map]}` | `Scout.Crawler.Scheduler` | `JobsLive`, `DashboardLive` |

Raw job maps from the crawler have string keys: `%{"title" => ..., "url" => ..., "company_id" => ...}`. They are **not** `%Job{}` structs — do not pass them directly to LiveView templates that expect structs.

## Session / User Identity

Scout does not have login. Users are identified by their CSRF session token:

```elixir
session_id = session["_csrf_token"] || "anonymous"
{:ok, user} = Scout.Accounts.get_or_create_user(%{email: "#{session_id}@scout.local"})
```

This pattern is used in `FilterLive` and `DashboardLive`. **Never** add `require_authenticated_user` to any route — there is no authentication system.

## UI Conventions

Scout uses **two co-existing UI layers**:

| Layer | Where used | Style |
| --- | --- | --- |
| **daisyUI** | `Layouts.app`, `LandingLive`, `FilterLive`, `DashboardLive` | `card`, `btn`, `stats`, `badge`, `navbar` |
| **Raw Tailwind** | `JobsLive` job cards | Scoutify-inspired: white cards, emerald accents, fine borders |

Do **not** mix daisyUI component classes (e.g. `btn`, `card`) into the `JobsLive` card design — it breaks the Scoutify aesthetic.

### Scoutify-Style Job Cards

The `/jobs` feed mimics Scoutify's design:
- White card, `border border-gray-200 rounded-lg`, hover `border-gray-300`
- Company logo: 48×48 with `border border-gray-100`, letter fallback if no `logo_url`
- Emerald accent: `text-emerald-600` for salary/time-ago, `bg-emerald-500 animate-pulse` for LIVE dot
- Attribute badges: colored borders by type (teal = on-site, sky = hybrid, emerald = remote, indigo = visa)
- Details expand: **client-side only** via `JS.toggle` — no server round-trip (description is preloaded from DB)
- `phx-update="ignore"` wraps the description `<div>` to prevent LiveView from overwriting expanded state

### Badge Color Reference

| Attribute | Tailwind classes |
| --- | --- |
| Remote | `border-emerald-500 text-emerald-700 bg-emerald-50` |
| On-site | `border-teal-500 text-teal-700 bg-teal-50` |
| Visa Sponsorship | `border-indigo-400 text-indigo-700 bg-indigo-50` |
| Full-time / Contract / Internship | `border-gray-200 text-gray-500 bg-white` |
| Entry / Mid / Senior | `border-gray-200 text-gray-500 bg-white` |

## Crawler Conventions

### Adding a New ATS Parser

1. Create `lib/scout/crawler/parsers/<ats_name>.ex` implementing `parse(doc, company) :: [job_attrs]`
2. Add a clause to `Scout.Crawler.Scraper.parse/3`:
   ```elixir
   defp parse("my_ats", doc, company), do: MyAts.parse(doc, company)
   ```
3. Set `ats_type: "my_ats"` on the company record.

### Parser Contract

Each parser receives a `LazyHTML` document and a `%Company{}` struct. It must return a list of maps with at minimum:

```elixir
%{
  title: string,
  url: string,
  company_id: integer,
  external_id: string   # recommended, enables upsert deduplication
}
```

Optional fields: `location`, `job_type`, `experience_level`, `remote`, `visa_sponsorship`, `description`, `discovered_at`.

## Skills — Load for Specialized Work

Use the `skill` tool to load the appropriate skill before starting specialized work:

| When you need to… | Load skill |
| --- | --- |
| Build or substantially change a feature (end-to-end) | `new-feature-workflow` |
| Create a detailed implementation plan | `planner` |
| Enforce naming and code quality conventions | `coding-standards` |
| Design context boundaries, OTP processes, or backend APIs | `backend-patterns` |
| Write tests first (TDD) | `tdd-workflow` |
| Design schemas, migrations, or optimize queries | `database-optimizer` |
| Build LiveView UI, Tailwind components, or JS interactions | `frontend-developer` |
| Design UX flows and information architecture | `ux-architect` |
| Review code for correctness and maintainability | `code-review` |
| Check for security vulnerabilities | `security-review` |
| Design system architecture or write ADRs | `software-architect` |
| Set up CI/CD, Docker, or deployments | `devops-automator` |
| Define pass/fail criteria before implementation | `eval-harness` |
| Write product briefs, user stories, or PRDs | `product-manager` |
| Run full quality verification before a PR | `verification-loop` |

## Project Guidelines

- Run `mix precommit` when all changes are complete and fix any pending issues. This runs: compile (warnings-as-errors), deps check, format, and full test suite.
- Use the included `:req` (`Req`) library for all HTTP requests. **Never** use `:httpoison`, `:tesla`, or `:httpc`.
- **Never** start the Phoenix dev server automatically.
- **Never** commit changes unless the user explicitly asks.

### Authentication & Scoping

Scout has **no login system**. All routes are public and use `pipe_through :browser` only. Users are identified by CSRF session token:

```elixir
session_id = session["_csrf_token"] || "anonymous"
{:ok, user} = Scout.Accounts.get_or_create_user(%{email: "#{session_id}@scout.local"})
```

- **Never** add `require_authenticated_user` or `UserAuth` on_mount hooks to any route.
- **Never** use `current_scope` — Scout has no `Scope` concept. Use `user_id` directly when scoping queries.
- For user-scoped context functions (filters, etc.), pass `user_id` as an argument, not a scope struct.

### Phoenix v1.8 Guidelines

- **Always** begin LiveView templates with `<Layouts.app flash={@flash}>` wrapping all inner content (no `current_scope` — Scout has no auth).
- `ScoutWeb.Layouts` is already aliased in `scout_web.ex` — no need to re-alias it.
- Phoenix v1.8 moved `<.flash_group>` into the `Layouts` module. **Forbidden** to call `<.flash_group>` outside `layouts.ex`.
- **Always** use the `<.icon name="hero-x-mark" class="w-5 h-5"/>` component for icons. **Never** use `Heroicons` modules directly.
- **Always** use the imported `<.input>` component from `core_components.ex` for form inputs. Overriding `class` removes all defaults — fully restyle when overriding.

### JS and CSS Guidelines

- Tailwind CSS v4 — **no** `tailwind.config.js`. The `app.css` import **must** be:

      @import "tailwindcss" source(none);
      @source "../css";
      @source "../js";
      @source "../../lib/scout_web";

- **Always** maintain this import syntax in `app.css`.
- **Never** use `@apply` in raw CSS.
- Only `app.js` and `app.css` bundles are supported. Import vendor deps into these files; never reference external `<script src>` or `<link href>` in layouts.
- **Never** write inline `<script>custom js</script>` tags in templates — use LiveView hooks instead.

### UI/UX & Design Guidelines

- Produce world-class UI focused on usability, aesthetics, and modern design principles.
- Implement subtle micro-interactions (hover effects, smooth transitions).
- Ensure clean typography, spacing, and layout balance.
- Focus on delightful details: hover states, loading indicators, and smooth page transitions.
- For **app layout, landing, filters, dashboard**: use daisyUI components (`card`, `btn`, `stats`, `badge`, `navbar`).
- For **`JobsLive` job cards**: use raw Tailwind utilities only — the Scoutify aesthetic must not be broken by daisyUI class names.


<!-- usage-rules-start -->

<!-- phoenix:elixir-start -->
## Elixir Guidelines

- Elixir lists **do not support index-based access via `[]`**. Use `Enum.at/2`, pattern matching, or `List`:

      # NEVER (invalid): mylist[i]
      # ALWAYS: Enum.at(mylist, i)

- Block expressions (`if`, `case`, `cond`) do not rebind outer variables — **always capture the result**:

      # INVALID — result is discarded inside the block
      if connected?(socket) do
        socket = assign(socket, :val, val)
      end

      # VALID — rebind from the expression
      socket =
        if connected?(socket) do
          assign(socket, :val, val)
        else
          socket
        end

- **Never** nest multiple modules in the same file — causes cyclic dependencies and compilation errors.
- **Never** use map access syntax (`changeset[:field]`) on structs. Use `my_struct.field` directly, or `Ecto.Changeset.get_field/2` for changesets.
- Use Elixir's stdlib for date/time (`Date`, `Time`, `DateTime`, `Calendar`). Don't add date libraries unless parsing is needed (use `date_time_parser` for that).
- **Never** use `String.to_atom/1` on user input — memory leak risk.
- Predicate function names must end in `?` and must **not** start with `is_` (e.g. `active?/1`, not `is_active/1`). Reserve `is_` names for guards.
- OTP primitives (`DynamicSupervisor`, `Registry`) require a `:name` in their child spec:

      {DynamicSupervisor, name: Scout.MyDynamicSup}
      DynamicSupervisor.start_child(Scout.MyDynamicSup, child_spec)

- Use `Task.async_stream(collection, fun, timeout: :infinity)` for concurrent enumeration with back-pressure.

## Mix Guidelines

- Read the docs before using a task: `mix help task_name`
- Debug test failures with `mix test test/my_test.exs` or `mix test --failed`
- **Avoid** `mix deps.clean --all` unless you have a specific reason.

## Test Guidelines

- **Always** use `start_supervised!/1` to start processes in tests — guarantees cleanup between tests.
- **Avoid** `Process.sleep/1` and `Process.alive?/1` in tests.
  - To wait for a process to finish, use `Process.monitor/1` and assert on the DOWN message:

        ref = Process.monitor(pid)
        assert_receive {:DOWN, ^ref, :process, ^pid, :normal}

  - To synchronize before the next call, use `_ = :sys.get_state(pid)` to ensure prior messages are handled.
<!-- phoenix:elixir-end -->

<!-- phoenix:phoenix-start -->
## Phoenix Guidelines

- Router `scope` blocks provide an alias prefix for all routes inside. **Never** create your own module alias for route definitions — the scope handles it:

      scope "/admin", ScoutWeb.Admin do
        pipe_through :browser
        live "/users", UserLive, :index  # → ScoutWeb.Admin.UserLive
      end

- `Phoenix.View` is not included in Phoenix 1.8. Do not use it.
<!-- phoenix:phoenix-end -->

<!-- phoenix:ecto-start -->
## Ecto Guidelines

- **Always** preload associations in queries when they'll be accessed in templates.
- `import Ecto.Query` when writing `seeds.exs`.
- `Ecto.Schema` fields use `:string` type even for text columns: `field :body, :string`.
- `Ecto.Changeset.validate_number/2` does not support `:allow_nil` — validations only run on non-nil changes by default; the option is never needed.
- **Always** use `Ecto.Changeset.get_field(changeset, :field)` to read changeset values — **never** `changeset[:field]`.
- Fields set programmatically (e.g. `user_id`) must **not** appear in `cast/2` — set them explicitly on the struct instead.
- **Always** generate migrations with `mix ecto.gen.migration migration_name_using_underscores`.
<!-- phoenix:ecto-end -->

<!-- phoenix:html-start -->
## Phoenix HTML Guidelines

- Templates always use `~H` sigil or `.html.heex` files. **Never** use `~E`.
- **Always** use `Phoenix.Component.form/1` and `inputs_for/1`. **Never** use the deprecated `Phoenix.HTML.form_for` or `Phoenix.HTML.inputs_for`.
- **Always** use `to_form/2` to build forms: `assign(socket, form: to_form(changeset))`. Access fields in templates via `@form[:field]`.
- **Always** add unique DOM IDs to key elements (forms, buttons) for testability.
- For app-wide template imports, add to `scout_web.ex`'s `html_helpers` block.
- `if/else` is supported; `if/else if` / `if/elsif` is **not**. **Always** use `cond` or `case` for multiple conditions in templates.
- Use `phx-no-curly-interpolation` on tags containing literal `{` or `}` (e.g. code snippets):

      <code phx-no-curly-interpolation>
        let obj = {key: "val"}
      </code>

- HEEx class attributes with multiple or conditional values **must** use list syntax `[...]`:

      <a class={[
        "px-2 text-white",
        @flag && "py-5",
        if(@cond, do: "border-red-500", else: "border-blue-100"),
      ]}>Text</a>

  **Never** omit the `[...]` — it raises a compile-time syntax error.

- **Never** use `<% Enum.each %>` for template content. **Always** use `<%= for item <- @collection do %>`.
- HEEx comments: `<%!-- comment --%>`. **Always** use this syntax for template comments.
- Use `{...}` for interpolation in tag **attributes** and tag body **values**. Use `<%= ... %>` **only** for block constructs (`if`, `cond`, `case`, `for`) inside tag bodies. **Never** use `<%= %>` inside tag attributes.

  **Always do this:**

      <div id={@id}>
        {@my_assign}
        <%= if @condition do %>
          {@another_assign}
        <% end %>
      </div>

  **Never do this** — terminates with a syntax error:

      <%!-- INVALID --%>
      <div id="<%= @invalid_interpolation %>">
        {if @invalid_block_construct do}
        {end}
      </div>
<!-- phoenix:html-end -->

<!-- phoenix:liveview-start -->
## Phoenix LiveView Guidelines

- **Never** use deprecated `live_redirect` / `live_patch`. Use `<.link navigate={...}>` / `<.link patch={...}>` in templates and `push_navigate` / `push_patch` in LiveViews.
- **Avoid LiveComponents** unless there is a strong, specific need.
- LiveViews are named `ScoutWeb.FeatureLive` (with `Live` suffix). The default `:browser` scope aliases `ScoutWeb`, so routes are just `live "/feature", FeatureLive`.

### LiveView Streams

**Always** use streams for rendered collections — never assign large lists directly to the socket.

| Operation | Code |
| --- | --- |
| Initial load / append | `stream(socket, :items, items)` |
| Reset (e.g. after filter) | `stream(socket, :items, items, reset: true)` |
| Prepend | `stream(socket, :items, [item], at: -1)` |
| Delete item | `stream_delete(socket, :items, item)` |
| Update/re-render item | `stream_insert(socket, :items, item)` |

Stream template pattern — `phx-update="stream"` on the parent, stream id on each child:

    <div id="items" phx-update="stream">
      <div :for={{id, item} <- @streams.items} id={id}>
        {item.name}
      </div>
    </div>

- Streams are **not enumerable** — cannot use `Enum.filter/2` etc. To filter, refetch data and `stream(..., reset: true)`.
- Streams don't support counting or empty-state detection. Track counts in a separate assign; use `hidden only:block` Tailwind classes for empty states.
- When an assign change should update content **inside** streamed items, you **must** also `stream_insert` those items to re-render them.
- **Never** use deprecated `phx-update="append"` or `phx-update="prepend"`.

### LiveView JavaScript Interop

- When `phx-hook` manages its own DOM: also set `phx-update="ignore"`.
- **Always** provide a unique DOM `id` alongside `phx-hook` — omitting it raises a compiler error.

#### Inline Colocated JS Hooks

**Never** write raw `<script>` tags in HEEx templates. **Always** use colocated hook script tags:

    <input type="text" id="user-phone" phx-hook=".PhoneNumber" />
    <script :type={Phoenix.LiveView.ColocatedHook} name=".PhoneNumber">
      export default {
        mounted() {
          this.el.addEventListener("input", e => {
            let match = this.el.value.replace(/\D/g, "").match(/^(\d{3})(\d{3})(\d{4})$/)
            if(match) {
              this.el.value = `${match[1]}-${match[2]}-${match[3]}`
            }
          })
        }
      }
    </script>

- Colocated hooks are automatically bundled into `app.js`.
- Colocated hook names **must** start with `.` (e.g. `.PhoneNumber`).

#### External phx-hook

Place in `assets/js/` and pass to `LiveSocket`:

    const MyHook = {
      mounted() { ... }
    }
    let liveSocket = new LiveSocket("/live", Socket, {
      hooks: { MyHook }
    });

#### Pushing Events Between Client and Server

Use `push_event/3` to push data from the server to a JS hook. **Always** return or rebind the socket:

    # Re-bind so event state is maintained
    socket = push_event(socket, "my_event", %{...})

    # Or return directly
    def handle_event("some_event", _, socket) do
      {:noreply, push_event(socket, "my_event", %{...})}
    end

Client receives via `this.handleEvent`:

    mounted() {
      this.handleEvent("my_event", data => console.log("from server:", data));
    }

Client pushes events to the server with `this.pushEvent`, server replies via `{:reply, payload, socket}`:

    mounted() {
      this.el.addEventListener("click", e => {
        this.pushEvent("my_event", { one: 1 }, reply => console.log("reply:", reply));
      })
    }

    def handle_event("my_event", %{"one" => 1}, socket) do
      {:reply, %{two: 2}, socket}
    end

### LiveView Tests

- Use `Phoenix.LiveViewTest` and `LazyHTML` (both included) for assertions.
- Form tests use `render_submit/2` and `render_change/2`.
- **Always** reference key DOM IDs you added in templates: `has_element?(view, "#my-form")`.
- **Never** assert against raw HTML strings — use `element/2`, `has_element?/2`, and similar.
- Test outcomes (what users see), not implementation details.
- For selector debugging, use `LazyHTML` to limit output:

      html = render(view)
      document = LazyHTML.from_fragment(html)
      LazyHTML.filter(document, "your-complex-selector") |> IO.inspect(label: "matches")

### Scout-Specific LiveView Patterns

#### Client-Side Details Toggle (JobsLive)

When a job card's description is **already preloaded** from the DB, expand/collapse entirely client-side with `JS.toggle` — no server round-trip:

```heex
<%!-- Toggle the details section and swap button labels simultaneously --%>
<button
  phx-click={
    JS.toggle(to: "#details-#{job.id}")
    |> JS.toggle(to: "#details-show-#{job.id}")
    |> JS.toggle(to: "#details-less-#{job.id}")
  }
>
  <span id={"details-show-#{job.id}"}>Details <.icon name="hero-chevron-down" class="w-3 h-3 inline" /></span>
  <span id={"details-less-#{job.id}"} class="hidden">Less <.icon name="hero-chevron-up" class="w-3 h-3 inline" /></span>
</button>

<%!-- Details section: hidden by default, no :if — always in DOM --%>
<div id={"details-#{job.id}"} class="hidden border-t border-gray-100 px-4 pt-4 pb-5">
  ...
</div>
```

`JS.toggle` adds `hidden` class when absent and removes it when present. This works perfectly for paired show/hide labels.

**Always** wrap the description `<div>` with `phx-update="ignore"` to prevent LiveView from collapsing expanded state on re-render:

```heex
<div id={"desc-wrap-#{job.id}"} phx-update="ignore">
  <p id={"desc-text-#{job.id}"} class="line-clamp-5 whitespace-pre-line">
    {job.description}
  </p>
</div>
```

#### Read-More Colocated Hook

Used in `JobsLive` to expand long descriptions without a server round-trip:

```heex
<button
  id={"read-more-#{job.id}"}
  phx-hook=".ReadMore"
  data-text={"desc-text-#{job.id}"}
  data-more={"desc-more-#{job.id}"}
>
  Read full description
</button>

<script :type={Phoenix.LiveView.ColocatedHook} name=".ReadMore">
  export default {
    mounted() {
      this.el.addEventListener("click", () => {
        const textEl = document.getElementById(this.el.dataset.text);
        const moreEl = document.getElementById(this.el.dataset.more);
        if (textEl) textEl.classList.remove("line-clamp-5");
        if (moreEl) moreEl.style.display = "none";
      });
    }
  }
</script>
```

### Form Handling

**Always** use `to_form/2` in the LiveView and `<.input>` in the template. Drive all form state from `@form` — **never** from `@changeset` — in templates.

    <%!-- ALWAYS (valid) --%>
    <.form for={@form} id="my-form" phx-change="validate" phx-submit="save">
      <.input field={@form[:field]} type="text" />
    </.form>

    <%!-- NEVER (causes errors) --%>
    <.form for={@changeset} id="my-form">
      <.input field={@changeset[:field]} type="text" />
    </.form>

- **Never** use `<.form let={f} ...>` — always use `<.form for={@form} ...>`.
- You are **forbidden** from accessing a changeset directly in templates.

#### Creating a Form from Params

    def handle_event("submitted", %{"user" => user_params}, socket) do
      {:noreply, assign(socket, form: to_form(user_params, as: :user))}
    end

When passing a plain map to `to_form/1`, it treats it as string-keyed form params.

#### Creating a Form from a Changeset

The `:as` option is inferred automatically from the schema name:

    %Scout.Users.User{}
    |> Ecto.Changeset.change()
    |> to_form()
    # Params arrive as %{"user" => user_params} on submit

In the template:

    <.form for={@form} id="user-form" phx-change="validate" phx-submit="save">
      <.input field={@form[:field]} type="text" />
    </.form>

Always give forms an explicit, unique DOM ID (e.g. `id="user-form"`).
<!-- phoenix:liveview-end -->

<!-- usage-rules-end -->

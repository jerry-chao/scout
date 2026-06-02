defmodule ScoutWeb.DashboardLive do
  use ScoutWeb, :live_view

  def mount(_params, session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(Scout.PubSub, "jobs")
    session_id = session["_csrf_token"] || "anonymous"
    {:ok, user} = Scout.Accounts.get_or_create_user(%{email: "#{session_id}@scout.local"})
    filters = Scout.Accounts.list_user_filters(user.id)
    total_jobs = Scout.Repo.aggregate(Scout.Jobs.Job, :count)
    total_companies = Scout.Repo.aggregate(Scout.Jobs.Company, :count)

    {:ok,
     assign(socket,
       user: user,
       filters: filters,
       new_jobs_count: 0,
       total_jobs: total_jobs,
       total_companies: total_companies
     )}
  end

  def handle_event("delete", %{"id" => id}, socket) do
    filter = Scout.Repo.get!(Scout.Accounts.UserFilter, id)
    {:ok, _} = Scout.Accounts.delete_user_filter(filter)
    filters = Scout.Accounts.list_user_filters(socket.assigns.user.id)
    {:noreply, assign(socket, filters: filters)}
  end

  def handle_info({:new_jobs, jobs}, socket) do
    {:noreply, assign(socket, new_jobs_count: socket.assigns.new_jobs_count + length(jobs))}
  end

  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <h2 class="text-2xl font-bold mb-8">Dashboard</h2>

      <div class="stats stats-vertical lg:stats-horizontal shadow w-full mb-10">
        <div class="stat">
          <div class="stat-title">Total Jobs</div>
          <div class="stat-value">{@total_jobs}</div>
        </div>
        <div class="stat">
          <div class="stat-title">Companies</div>
          <div class="stat-value">{@total_companies}</div>
        </div>
        <div class="stat">
          <div class="stat-title">Active Filters</div>
          <div class="stat-value">{length(@filters)}</div>
        </div>
        <div class="stat">
          <div class="stat-title">New Jobs (live)</div>
          <div class="stat-value text-primary flex items-center gap-2">
            {@new_jobs_count}
            <span :if={@new_jobs_count > 0} class="w-3 h-3 rounded-full bg-primary animate-pulse" />
          </div>
        </div>
      </div>

      <div class="flex items-center justify-between mb-4">
        <h3 class="text-lg font-semibold">Your Filters</h3>
        <.link navigate={~p"/filters"} class="btn btn-primary btn-sm">+ New Filter</.link>
      </div>

      <div :if={@filters != []} class="space-y-3">
        <div :for={f <- @filters} class="card bg-base-200">
          <div class="card-body p-4 flex-row items-center justify-between">
            <div>
              <div class="font-medium">{f.name}</div>
              <div class="flex flex-wrap gap-1 mt-1">
                <span :for={role <- f.roles} class="badge badge-ghost badge-sm">{role}</span>
                <span :for={loc <- f.locations} class="badge badge-ghost badge-sm">{loc}</span>
                <span :if={f.remote_only} class="badge badge-success badge-sm">Remote</span>
                <span :if={f.visa_sponsorship} class="badge badge-info badge-sm">Visa</span>
              </div>
            </div>
            <button
              phx-click="delete"
              phx-value-id={f.id}
              data-confirm="Delete this filter?"
              class="btn btn-ghost btn-sm text-error"
            >
              Delete
            </button>
          </div>
        </div>
      </div>

      <div :if={@filters == []} class="card bg-base-200 border-2 border-dashed border-base-300">
        <div class="card-body items-center text-center">
          <p class="opacity-50">No filters yet.</p>
          <.link navigate={~p"/filters"} class="link link-primary mt-2">
            Create your first filter →
          </.link>
        </div>
      </div>
    </Layouts.app>
    """
  end
end

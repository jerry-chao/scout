defmodule ScoutWeb.JobsLive do
  use ScoutWeb, :live_view

  def mount(_params, _session, socket) do
    if connected?(socket), do: Phoenix.PubSub.subscribe(Scout.PubSub, "jobs")
    jobs = Scout.Jobs.list_jobs(%{})
    {:ok, assign(socket, jobs: jobs, filters: %{}, new_count: 0)}
  end

  def handle_event("filter", params, socket) do
    filters =
      %{}
      |> maybe_put(:title, params["search"])
      |> maybe_put(:location, params["location"])
      |> maybe_put(:job_type, params["job_type"])
      |> maybe_put_bool(:remote, params["remote"])

    jobs = Scout.Jobs.list_jobs(filters)
    {:noreply, assign(socket, jobs: jobs, filters: filters)}
  end

  def handle_info({:new_jobs, new_jobs}, socket) do
    {:noreply, assign(socket, jobs: new_jobs ++ socket.assigns.jobs, new_count: socket.assigns.new_count + length(new_jobs))}
  end

  defp maybe_put(map, _key, val) when val in [nil, ""], do: map
  defp maybe_put(map, key, val), do: Map.put(map, key, val)
  defp maybe_put_bool(map, _key, val) when val in [nil, "false", false], do: map
  defp maybe_put_bool(map, key, _val), do: Map.put(map, key, true)

  defp time_ago(nil), do: ""
  defp time_ago(dt) do
    diff = DateTime.diff(DateTime.utc_now(), dt, :second)
    cond do
      diff < 60 -> "just now"
      diff < 3600 -> "#{div(diff, 60)}m ago"
      diff < 86400 -> "#{div(diff, 3600)}h ago"
      true -> "#{div(diff, 86400)}d ago"
    end
  end

  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="flex gap-8">
        <%!-- Sidebar --%>
        <aside class="w-72 shrink-0">
          <div class="card bg-base-200 sticky top-24">
            <div class="card-body">
              <h3 class="card-title text-sm uppercase tracking-wider">Filters</h3>
              <form phx-change="filter" class="space-y-3">
                <input name="search" type="text" placeholder="Search job titles..."
                  value={@filters[:title]} class="input input-bordered input-sm w-full" />
                <input name="location" type="text" placeholder="Location..."
                  value={@filters[:location]} class="input input-bordered input-sm w-full" />
                <select name="job_type" class="select select-bordered select-sm w-full">
                  <option value="">All Types</option>
                  <option value="full_time" selected={@filters[:job_type] == "full_time"}>Full Time</option>
                  <option value="contract" selected={@filters[:job_type] == "contract"}>Contract</option>
                  <option value="internship" selected={@filters[:job_type] == "internship"}>Internship</option>
                </select>
                <label class="label cursor-pointer justify-start gap-2">
                  <input type="checkbox" name="remote" value="true" checked={@filters[:remote]} class="checkbox checkbox-sm checkbox-primary" />
                  <span class="label-text">Remote only</span>
                </label>
              </form>
            </div>
          </div>
        </aside>

        <%!-- Job List --%>
        <div class="flex-1 min-w-0">
          <div class="flex items-center justify-between mb-6">
            <h2 class="text-xl font-bold">{length(@jobs)} Jobs</h2>
            <div :if={@new_count > 0} class="badge badge-primary badge-outline gap-1">
              <span class="w-2 h-2 rounded-full bg-primary animate-pulse" />
              {@new_count} new
            </div>
          </div>

          <div class="space-y-3">
            <div :for={job <- @jobs} class="card bg-base-200 hover:bg-base-300 transition group">
              <div class="card-body p-4 flex-row items-start justify-between gap-4">
                <div class="min-w-0">
                  <div class="flex items-center gap-2 flex-wrap">
                    <h3 class="font-semibold">{job.title}</h3>
                    <span :if={job.remote} class="badge badge-success badge-sm">Remote</span>
                    <span :if={job.visa_sponsorship} class="badge badge-info badge-sm">Visa</span>
                  </div>
                  <div class="mt-1 flex items-center gap-2 text-sm opacity-60 flex-wrap">
                    <span :if={job.company} class="font-medium opacity-80">{job.company.name}</span>
                    <span :if={job.company}>·</span>
                    <span>{job.location}</span>
                    <span>·</span>
                    <span class="badge badge-ghost badge-xs">{job.job_type}</span>
                    <span>·</span>
                    <span>{job.experience_level}</span>
                  </div>
                </div>
                <div class="flex shrink-0 items-center gap-3">
                  <span class="text-xs opacity-50">{time_ago(job.discovered_at)}</span>
                  <a href={job.url} target="_blank" class="btn btn-primary btn-xs opacity-0 group-hover:opacity-100 transition">
                    Apply →
                  </a>
                </div>
              </div>
            </div>
          </div>

          <p :if={@jobs == []} class="text-center opacity-50 py-12">No jobs match your filters.</p>
        </div>
      </div>
    </Layouts.app>
    """
  end
end

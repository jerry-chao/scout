defmodule ScoutWeb.FilterLive do
  use ScoutWeb, :live_view

  def mount(_params, session, socket) do
    session_id = session["_csrf_token"] || "anonymous"
    {:ok, user} = Scout.Accounts.get_or_create_user(%{email: "#{session_id}@scout.local"})
    filters = Scout.Accounts.list_user_filters(user.id)

    {:ok,
     assign(socket,
       user: user,
       filters: filters,
       form: %{"name" => "", "roles" => "", "locations" => ""}
     )}
  end

  def handle_event("save", %{"filter" => params}, socket) do
    attrs = %{
      user_id: socket.assigns.user.id,
      name: params["name"] || "My Filter",
      roles: split_list(params["roles"]),
      locations: split_list(params["locations"]),
      job_types: Map.keys(params["job_types"] || %{}),
      experience_levels: Map.keys(params["experience_levels"] || %{}),
      remote_only: params["remote_only"] == "true",
      visa_sponsorship: params["visa_sponsorship"] == "true"
    }

    case Scout.Accounts.create_user_filter(attrs) do
      {:ok, _} ->
        filters = Scout.Accounts.list_user_filters(socket.assigns.user.id)

        {:noreply,
         assign(socket, filters: filters, form: %{"name" => "", "roles" => "", "locations" => ""})
         |> put_flash(:info, "Filter saved!")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Could not save filter.")}
    end
  end

  defp split_list(nil), do: []

  defp split_list(s),
    do: s |> String.split(",") |> Enum.map(&String.trim/1) |> Enum.reject(&(&1 == ""))

  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="max-w-2xl mx-auto">
        <h2 class="text-2xl font-bold mb-2">Set Up Job Alerts</h2>
        <p class="opacity-70 mb-8">
          Configure your preferences once. Matching jobs come to you automatically.
        </p>

        <form phx-submit="save" class="card bg-base-200">
          <div class="card-body space-y-4">
            <div class="form-control">
              <label class="label"><span class="label-text">Filter Name</span></label>
              <input
                name="filter[name]"
                value={@form["name"]}
                required
                placeholder="e.g. My Tech Filter"
                class="input input-bordered"
              />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">Roles (comma-separated)</span></label>
              <input
                name="filter[roles]"
                value={@form["roles"]}
                placeholder="Software Engineer, ML Engineer..."
                class="input input-bordered"
              />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">Locations (comma-separated)</span></label>
              <input
                name="filter[locations]"
                value={@form["locations"]}
                placeholder="Remote, San Francisco..."
                class="input input-bordered"
              />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">Job Types</span></label>
              <div class="flex flex-wrap gap-4">
                <label
                  :for={
                    {val, label} <- [
                      {"full_time", "Full Time"},
                      {"contract", "Contract"},
                      {"internship", "Internship"}
                    ]
                  }
                  class="label cursor-pointer gap-2"
                >
                  <input
                    type="checkbox"
                    name={"filter[job_types][#{val}]"}
                    value="true"
                    class="checkbox checkbox-sm checkbox-primary"
                  />
                  <span class="label-text">{label}</span>
                </label>
              </div>
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">Experience Levels</span></label>
              <div class="flex flex-wrap gap-4">
                <label
                  :for={{val, label} <- [{"entry", "Entry"}, {"mid", "Mid"}, {"senior", "Senior"}]}
                  class="label cursor-pointer gap-2"
                >
                  <input
                    type="checkbox"
                    name={"filter[experience_levels][#{val}]"}
                    value="true"
                    class="checkbox checkbox-sm checkbox-primary"
                  />
                  <span class="label-text">{label}</span>
                </label>
              </div>
            </div>
            <div class="flex gap-6">
              <label class="label cursor-pointer gap-2">
                <input
                  type="checkbox"
                  name="filter[remote_only]"
                  value="true"
                  class="checkbox checkbox-sm checkbox-primary"
                />
                <span class="label-text">Remote only</span>
              </label>
              <label class="label cursor-pointer gap-2">
                <input
                  type="checkbox"
                  name="filter[visa_sponsorship]"
                  value="true"
                  class="checkbox checkbox-sm checkbox-primary"
                />
                <span class="label-text">Visa sponsorship</span>
              </label>
            </div>
            <button type="submit" class="btn btn-primary w-full">Save Filter</button>
          </div>
        </form>

        <div :if={@filters != []} class="mt-10">
          <h3 class="text-lg font-semibold mb-4">Your Saved Filters</h3>
          <div class="space-y-3">
            <div :for={f <- @filters} class="card bg-base-200">
              <div class="card-body p-4 flex-row items-center justify-between">
                <div>
                  <div class="font-medium">{f.name}</div>
                  <div class="text-sm opacity-60 mt-1">
                    <span :if={f.roles != []}>Roles: {Enum.join(f.roles, ", ")}</span>
                    <span :if={f.locations != []}>
                       · Locations:   {Enum.join(f.locations, ", ")}
                    </span>
                    <span :if={f.remote_only}> · Remote</span>
                    <span :if={f.visa_sponsorship}> · Visa</span>
                  </div>
                </div>
                <span class="badge badge-success badge-sm">Active</span>
              </div>
            </div>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end
end

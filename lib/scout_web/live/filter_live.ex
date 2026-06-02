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
      name: params["name"] || "我的过滤器",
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
         |> put_flash(:info, "过滤器已保存！")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "保存失败，请重试。")}
    end
  end

  defp split_list(nil), do: []

  defp split_list(s),
    do: s |> String.split(",") |> Enum.map(&String.trim/1) |> Enum.reject(&(&1 == ""))

  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <div class="max-w-2xl mx-auto">
        <h2 class="text-2xl font-bold mb-2">设置职位提醒</h2>
        <p class="opacity-70 mb-8">
          一次配置，匹配的职位自动推送到你。
        </p>

        <form phx-submit="save" class="card bg-base-200">
          <div class="card-body space-y-4">
            <div class="form-control">
              <label class="label"><span class="label-text">过滤器名称</span></label>
              <input
                name="filter[name]"
                value={@form["name"]}
                required
                placeholder="例：我的技术岗过滤器"
                class="input input-bordered"
              />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">职位关键词（逗号分隔）</span></label>
              <input
                name="filter[roles]"
                value={@form["roles"]}
                placeholder="软件工程师, 机器学习工程师..."
                class="input input-bordered"
              />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">地点（逗号分隔）</span></label>
              <input
                name="filter[locations]"
                value={@form["locations"]}
                placeholder="远程, 北京, 上海..."
                class="input input-bordered"
              />
            </div>
            <div class="form-control">
              <label class="label"><span class="label-text">工作类型</span></label>
              <div class="flex flex-wrap gap-4">
                <label
                  :for={
                    {val, label} <- [
                      {"full_time", "全职"},
                      {"contract", "合同工"},
                      {"internship", "实习"}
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
              <label class="label"><span class="label-text">经验要求</span></label>
              <div class="flex flex-wrap gap-4">
                <label
                  :for={{val, label} <- [{"entry", "初级"}, {"mid", "中级"}, {"senior", "高级"}]}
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
                <span class="label-text">仅远程</span>
              </label>
              <label class="label cursor-pointer gap-2">
                <input
                  type="checkbox"
                  name="filter[visa_sponsorship]"
                  value="true"
                  class="checkbox checkbox-sm checkbox-primary"
                />
                <span class="label-text">签证担保</span>
              </label>
            </div>
            <button type="submit" class="btn btn-primary w-full">保存过滤器</button>
          </div>
        </form>

        <div :if={@filters != []} class="mt-10">
          <h3 class="text-lg font-semibold mb-4">已保存的过滤器</h3>
          <div class="space-y-3">
            <div :for={f <- @filters} class="card bg-base-200">
              <div class="card-body p-4 flex-row items-center justify-between">
                <div>
                  <div class="font-medium">{f.name}</div>
                  <div class="text-sm opacity-60 mt-1">
                    <span :if={f.roles != []}>职位：{Enum.join(f.roles, "、")}</span>
                    <span :if={f.locations != []}>
                       · 地点：{Enum.join(f.locations, "、")}
                    </span>
                    <span :if={f.remote_only}> · 远程</span>
                    <span :if={f.visa_sponsorship}> · 签证</span>
                  </div>
                </div>
                <span class="badge badge-success badge-sm">已启用</span>
              </div>
            </div>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end
end

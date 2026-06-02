defmodule ScoutWeb.JobsLive do
  use ScoutWeb, :live_view

  # ── Mount ────────────────────────────────────────────────────────────────────

  def mount(_params, _session, socket) do
    if connected?(socket) do
      Phoenix.PubSub.subscribe(Scout.PubSub, "jobs")
    end

    filters = %{}
    jobs = Scout.Jobs.list_jobs(filters)
    total = Scout.Jobs.count_jobs(filters)
    last_at = Scout.Jobs.last_discovered_at()

    {:ok,
     socket
     |> assign(:filters, filters)
     |> assign(:total_count, total)
     |> assign(:new_count, 0)
     |> assign(:show_filters, false)
     |> assign(:last_scan_at, last_at)
     |> stream(:jobs, jobs)}
  end

  # ── Events ───────────────────────────────────────────────────────────────────

  def handle_event("toggle_filters", _params, socket) do
    {:noreply, assign(socket, :show_filters, not socket.assigns.show_filters)}
  end

  def handle_event("filter", params, socket) do
    filters = build_filters(params)
    jobs = Scout.Jobs.list_jobs(filters)
    total = Scout.Jobs.count_jobs(filters)

    {:noreply,
     socket
     |> assign(:filters, filters)
     |> assign(:total_count, total)
     |> stream(:jobs, jobs, reset: true)}
  end

  def handle_event("refresh", _params, socket) do
    filters = socket.assigns.filters
    jobs = Scout.Jobs.list_jobs(filters)
    total = Scout.Jobs.count_jobs(filters)
    last_at = Scout.Jobs.last_discovered_at()

    {:noreply,
     socket
     |> assign(:total_count, total)
     |> assign(:new_count, 0)
     |> assign(:last_scan_at, last_at)
     |> stream(:jobs, jobs, reset: true)}
  end

  # ── PubSub ───────────────────────────────────────────────────────────────────

  def handle_info({:new_jobs, new_jobs}, socket) do
    {:noreply,
     socket
     |> assign(:new_count, socket.assigns.new_count + length(new_jobs))
     |> assign(:last_scan_at, DateTime.utc_now())}
  end

  # ── Helpers ──────────────────────────────────────────────────────────────────

  defp build_filters(params) do
    %{}
    |> maybe_put(:title, params["search"])
    |> maybe_put(:location, params["location"])
    |> maybe_put(:job_type, params["job_type"])
    |> maybe_put(:experience_level, params["experience"])
    |> maybe_put_bool(:remote, params["remote"])
    |> maybe_put_bool(:visa_sponsorship, params["visa"])
  end

  defp maybe_put(map, _key, val) when val in [nil, ""], do: map
  defp maybe_put(map, key, val), do: Map.put(map, key, val)

  defp maybe_put_bool(map, _key, val) when val in [nil, "false", false], do: map
  defp maybe_put_bool(map, key, _val), do: Map.put(map, key, true)

  defp time_ago(nil), do: "从未"

  defp time_ago(%DateTime{} = dt) do
    diff = DateTime.diff(DateTime.utc_now(), dt, :second)

    cond do
      diff < 60 -> "刚刚"
      diff < 3600 -> "#{div(diff, 60)} 分钟前"
      diff < 86400 -> "#{div(diff, 3600)} 小时前"
      true -> "#{div(diff, 86400)} 天前"
    end
  end

  defp remote_inline_badge(job) do
    if job.remote,
      do: {"远程", "text-emerald-700 bg-emerald-50 border border-emerald-200"},
      else: nil
  end

  defp attribute_badges(job) do
    [
      if(job.remote,
        do: {"远程", "border-emerald-500 text-emerald-700 bg-emerald-50"},
        else: {"现场", "border-teal-500 text-teal-700 bg-teal-50"}
      ),
      if(job.visa_sponsorship,
        do: {"签证担保", "border-indigo-400 text-indigo-700 bg-indigo-50"}
      ),
      if(job.job_type,
        do: {format_job_type(job.job_type), "border-gray-200 text-gray-500 bg-white"}
      ),
      if(job.experience_level,
        do: {format_experience(job.experience_level), "border-gray-200 text-gray-500 bg-white"}
      )
    ]
    |> Enum.reject(&is_nil/1)
  end

  defp format_job_type("full_time"), do: "全职"
  defp format_job_type("contract"), do: "合同工"
  defp format_job_type("internship"), do: "实习"
  defp format_job_type(t), do: t

  defp format_experience("entry"), do: "初级"
  defp format_experience("mid"), do: "中级"
  defp format_experience("senior"), do: "高级"
  defp format_experience(e), do: e

  defp active_filter_count(filters) do
    Enum.count(filters, fn {_, v} -> v not in [nil, "", false] end)
  end

  # ── Template ─────────────────────────────────────────────────────────────────

  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <%!-- Top toolbar --%>
      <div class="flex items-center justify-between py-3 border-b border-dashed border-gray-200">
        <div class="flex items-center gap-3">
          <button
            id="filters-toggle"
            phx-click="toggle_filters"
            class={[
              "flex items-center gap-2 text-xs font-semibold uppercase tracking-wider border rounded px-3 py-1.5 transition-colors",
              if(@show_filters,
                do: "bg-emerald-50 text-emerald-700 border-emerald-300",
                else: "text-gray-600 border-gray-300 hover:bg-gray-50"
              )
            ]}
          >
            <.icon name="hero-adjustments-horizontal" class="w-4 h-4" /> 筛选
            <span
              :if={active_filter_count(@filters) > 0}
              class="inline-flex items-center justify-center w-4 h-4 rounded-full bg-emerald-500 text-white text-[9px] font-bold"
            >
              {active_filter_count(@filters)}
            </span>
          </button>
          <div class="flex items-center gap-1.5 text-sm font-bold text-emerald-600">
            <span class="w-2 h-2 bg-emerald-500 rounded-full animate-pulse" /> 实时
          </div>
        </div>
        <div class="flex items-center gap-4 text-sm text-gray-500">
          <span>
            上次扫描：<span class="text-gray-700 font-medium">{time_ago(@last_scan_at)}</span>
            <button
              phx-click="refresh"
              class="ml-1 text-gray-400 hover:text-gray-600 transition-colors align-middle"
              title="Refresh"
            >
              <.icon name="hero-arrow-path" class="w-3.5 h-3.5 inline" />
            </button>
          </span>
          <span>
            <span class="font-bold text-gray-800">{@total_count}</span>
            <span class="text-gray-400"> 个匹配</span>
          </span>
        </div>
      </div>

      <%!-- Filter panel --%>
      <div :if={@show_filters} class="border-b border-gray-200 py-4">
        <form phx-change="filter" class="flex flex-wrap gap-4 items-end">
          <%!-- Title search --%>
          <div class="flex flex-col gap-1 min-w-48">
            <label class="text-[10px] font-bold uppercase tracking-wider text-gray-400">
              搜索
            </label>
            <input
              name="search"
              type="text"
              placeholder="职位名称…"
              value={@filters[:title]}
              class="border border-gray-200 rounded px-3 py-1.5 text-sm text-gray-800 placeholder-gray-400 focus:outline-none focus:border-emerald-400 focus:ring-1 focus:ring-emerald-400"
            />
          </div>
          <%!-- Location --%>
          <div class="flex flex-col gap-1 min-w-40">
            <label class="text-[10px] font-bold uppercase tracking-wider text-gray-400">
              地点
            </label>
            <input
              name="location"
              type="text"
              placeholder="城市或国家…"
              value={@filters[:location]}
              class="border border-gray-200 rounded px-3 py-1.5 text-sm text-gray-800 placeholder-gray-400 focus:outline-none focus:border-emerald-400 focus:ring-1 focus:ring-emerald-400"
            />
          </div>
          <%!-- Job type --%>
          <div class="flex flex-col gap-1">
            <label class="text-[10px] font-bold uppercase tracking-wider text-gray-400">
              工作类型
            </label>
            <div class="flex gap-1">
              <%= for {label, val} <- [{"全部", ""}, {"全职", "full_time"}, {"合同工", "contract"}, {"实习", "internship"}] do %>
                <label class={[
                  "cursor-pointer text-xs font-medium px-2.5 py-1.5 rounded border transition-colors",
                  if(
                    @filters[:job_type] == val or
                      (val == "" and not Map.has_key?(@filters, :job_type)),
                    do: "bg-emerald-50 text-emerald-700 border-emerald-300",
                    else: "text-gray-500 border-gray-200 hover:bg-gray-50"
                  )
                ]}>
                  <input
                    type="radio"
                    name="job_type"
                    value={val}
                    class="sr-only"
                    checked={
                      @filters[:job_type] == val or
                        (val == "" and not Map.has_key?(@filters, :job_type))
                    }
                  />
                  {label}
                </label>
              <% end %>
            </div>
          </div>
          <%!-- Experience --%>
          <div class="flex flex-col gap-1">
            <label class="text-[10px] font-bold uppercase tracking-wider text-gray-400">
              经验
            </label>
            <div class="flex gap-1">
              <%= for {label, val} <- [{"全部", ""}, {"初级", "entry"}, {"中级", "mid"}, {"高级", "senior"}] do %>
                <label class={[
                  "cursor-pointer text-xs font-medium px-2.5 py-1.5 rounded border transition-colors",
                  if(
                    @filters[:experience_level] == val or
                      (val == "" and not Map.has_key?(@filters, :experience_level)),
                    do: "bg-emerald-50 text-emerald-700 border-emerald-300",
                    else: "text-gray-500 border-gray-200 hover:bg-gray-50"
                  )
                ]}>
                  <input
                    type="radio"
                    name="experience"
                    value={val}
                    class="sr-only"
                    checked={
                      @filters[:experience_level] == val or
                        (val == "" and not Map.has_key?(@filters, :experience_level))
                    }
                  />
                  {label}
                </label>
              <% end %>
            </div>
          </div>
          <%!-- Toggles --%>
          <div class="flex flex-col gap-1">
            <label class="text-[10px] font-bold uppercase tracking-wider text-gray-400">
              选项
            </label>
            <div class="flex gap-2">
              <label class={[
                "cursor-pointer flex items-center gap-1.5 text-xs font-medium px-2.5 py-1.5 rounded border transition-colors",
                if(@filters[:remote],
                  do: "bg-emerald-50 text-emerald-700 border-emerald-300",
                  else: "text-gray-500 border-gray-200 hover:bg-gray-50"
                )
              ]}>
                <input
                  type="checkbox"
                  name="remote"
                  value="true"
                  checked={@filters[:remote]}
                  class="sr-only"
                /> 远程
              </label>
              <label class={[
                "cursor-pointer flex items-center gap-1.5 text-xs font-medium px-2.5 py-1.5 rounded border transition-colors",
                if(@filters[:visa_sponsorship],
                  do: "bg-indigo-50 text-indigo-700 border-indigo-300",
                  else: "text-gray-500 border-gray-200 hover:bg-gray-50"
                )
              ]}>
                <input
                  type="checkbox"
                  name="visa"
                  value="true"
                  checked={@filters[:visa_sponsorship]}
                  class="sr-only"
                /> 签证担保
              </label>
            </div>
          </div>
        </form>
      </div>

      <%!-- JOBS tab + new-jobs banner --%>
      <div class="flex items-center justify-between border-b border-gray-200">
        <div class="flex">
          <button class="px-0 py-2.5 text-sm font-bold text-gray-900 border-b-2 border-emerald-500 mr-6">
            职位
          </button>
          <button class="px-0 py-2.5 text-sm font-medium text-gray-400 hover:text-gray-600 mr-6 transition-colors">
            排行榜
          </button>
        </div>

        <button
          :if={@new_count > 0}
          phx-click="refresh"
          class="flex items-center gap-1.5 text-xs font-semibold text-emerald-700 bg-emerald-50 hover:bg-emerald-100 border border-emerald-200 rounded-full px-3 py-1 mb-1 transition-colors"
        >
          <span class="w-1.5 h-1.5 bg-emerald-500 rounded-full animate-pulse" />
          {@new_count} 个新职位 — 点击刷新
        </button>
      </div>

      <%!-- Job stream --%>
      <div id="jobs" phx-update="stream" class="mt-3 space-y-2">
        <div :for={{dom_id, job} <- @streams.jobs} id={dom_id}>
          <div class="border border-gray-200 rounded-lg bg-white hover:border-gray-300 transition-colors duration-150">
            <%!-- Card header row --%>
            <div class="flex items-start gap-4 p-4">
              <%!-- Company logo --%>
              <div class="w-12 h-12 flex-shrink-0 rounded border border-gray-100 bg-white overflow-hidden flex items-center justify-center">
                <img
                  :if={job.company && job.company.logo_url}
                  src={job.company.logo_url}
                  alt={job.company && job.company.name}
                  class="w-full h-full object-contain p-0.5"
                />
                <span
                  :if={!(job.company && job.company.logo_url)}
                  class="text-xl font-bold text-gray-300 uppercase"
                >
                  {String.first((job.company && job.company.name) || "?")}
                </span>
              </div>

              <%!-- Title + meta --%>
              <div class="flex-1 min-w-0">
                <h3 class="font-semibold text-gray-900 text-[15px] leading-snug">
                  {job.title}
                </h3>
                <div class="flex flex-wrap items-center gap-x-2 gap-y-1 mt-1 text-sm text-gray-500">
                  <span :if={job.company} class="font-medium text-gray-700">
                    {job.company.name}
                  </span>
                  <span :if={job.company && job.location} class="text-gray-300">·</span>
                  <span :if={job.location}>{job.location}</span>
                  <%= if badge = remote_inline_badge(job) do %>
                    <span class="text-gray-300">·</span>
                    <span class={[
                      "text-[10px] font-bold uppercase px-1.5 py-0.5 rounded tracking-wide",
                      elem(badge, 1)
                    ]}>
                      {elem(badge, 0)}
                    </span>
                  <% end %>
                  <span :if={job.visa_sponsorship} class="text-gray-300">·</span>
                  <span
                    :if={job.visa_sponsorship}
                    class="text-[10px] font-bold uppercase px-1.5 py-0.5 rounded tracking-wide text-indigo-700 bg-indigo-50 border border-indigo-200"
                  >
                    签证
                  </span>
                </div>
              </div>

              <%!-- Actions + time --%>
              <div class="flex-shrink-0 flex flex-col items-end gap-2">
                <div class="flex items-center gap-2">
                  <%!-- Share (decorative) --%>
                  <button class="flex items-center gap-1 text-xs text-gray-500 border border-gray-200 rounded px-2 py-1 hover:bg-gray-50 transition-colors">
                    <.icon name="hero-share" class="w-3 h-3" /> 分享
                  </button>

                  <%!-- Details toggle (pure client-side JS) --%>
                  <button
                    id={"details-btn-#{job.id}"}
                    phx-click={
                      JS.toggle(to: "#details-#{job.id}")
                      |> JS.toggle(to: "#details-show-#{job.id}")
                      |> JS.toggle(to: "#details-less-#{job.id}")
                    }
                    class="flex items-center gap-1 text-xs text-gray-500 border border-gray-200 rounded px-2 py-1 hover:bg-gray-50 transition-colors"
                  >
                    <span id={"details-show-#{job.id}"}>
                      详情 <.icon name="hero-chevron-down" class="w-3 h-3 inline" />
                    </span>
                    <span id={"details-less-#{job.id}"} class="hidden">
                      收起 <.icon name="hero-chevron-up" class="w-3 h-3 inline" />
                    </span>
                  </button>

                  <%!-- Time badge --%>
                  <span class="flex items-center gap-1 text-xs text-emerald-600 font-medium whitespace-nowrap">
                    <span class="w-1.5 h-1.5 bg-emerald-500 rounded-full" />
                    {time_ago(job.discovered_at)}
                  </span>
                </div>

                <%!-- Apply button --%>
                <a
                  href={job.url}
                  target="_blank"
                  rel="noopener noreferrer"
                  class="flex items-center gap-1.5 text-xs font-bold text-gray-500 bg-gray-100 hover:bg-gray-200 border border-gray-200 rounded px-3 py-1.5 transition-colors tracking-wide"
                >
                  <.icon name="hero-arrow-top-right-on-square" class="w-3 h-3" /> 申请
                </a>
              </div>
            </div>

            <%!-- Expanded details (hidden by default, toggled via JS) --%>
            <div id={"details-#{job.id}"} class="hidden border-t border-gray-100 px-4 pt-4 pb-5">
              <%!-- Attribute badges --%>
              <div class="flex flex-wrap gap-2 mb-4">
                <span
                  :for={{label, cls} <- attribute_badges(job)}
                  class={[
                    "text-[10px] font-bold uppercase tracking-widest px-2 py-1 rounded border",
                    cls
                  ]}
                >
                  {label}
                </span>
              </div>

              <%!-- Description --%>
              <%= if job.description do %>
                <div
                  id={"desc-wrap-#{job.id}"}
                  phx-update="ignore"
                  class="text-sm text-gray-600 leading-relaxed"
                >
                  <p
                    id={"desc-text-#{job.id}"}
                    class="line-clamp-5 whitespace-pre-line text-sm text-gray-600 leading-relaxed"
                  >
                    {job.description}
                  </p>
                  <div
                    :if={String.length(job.description) > 450}
                    id={"desc-more-#{job.id}"}
                    class="flex justify-center mt-4"
                  >
                    <button
                      id={"read-more-#{job.id}"}
                      phx-hook=".ReadMore"
                      data-text={"desc-text-#{job.id}"}
                      data-more={"desc-more-#{job.id}"}
                      class="text-xs font-semibold text-emerald-700 bg-emerald-50 hover:bg-emerald-100 border border-emerald-200 rounded-full px-5 py-1.5 transition-colors"
                    >
                      查看完整描述
                    </button>
                  </div>
                </div>
              <% else %>
                <p class="text-sm text-gray-400 italic">暂无职位描述。</p>
              <% end %>

              <%!-- View on company site --%>
              <div class="mt-5 pt-3 border-t border-gray-100">
                <a
                  href={job.url}
                  target="_blank"
                  rel="noopener noreferrer"
                  class="inline-flex items-center gap-1.5 text-xs font-semibold text-gray-400 hover:text-emerald-600 transition-colors"
                >
                  <.icon name="hero-arrow-top-right-on-square" class="w-4 h-4" /> 在公司官网查看
                </a>
              </div>
            </div>
          </div>
        </div>
      </div>

      <%!-- Empty state --%>
      <div
        :if={@total_count == 0}
        class="flex flex-col items-center gap-3 py-20 text-gray-400"
      >
        <.icon name="hero-briefcase" class="w-10 h-10" />
        <p class="text-sm">没有符合筛选条件的职位。</p>
        <button
          :if={active_filter_count(@filters) > 0}
          phx-click="filter"
          class="text-xs text-emerald-600 hover:underline"
        >
          清除筛选
        </button>
      </div>

      <%!-- .ReadMore hook: expand description on click --%>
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
    </Layouts.app>
    """
  end
end

defmodule ScoutWeb.LandingLive do
  use ScoutWeb, :live_view

  def mount(_params, _session, socket) do
    job_count = Scout.Repo.aggregate(Scout.Jobs.Job, :count)
    company_count = Scout.Repo.aggregate(Scout.Jobs.Company, :count)
    {:ok, assign(socket, job_count: job_count, company_count: company_count)}
  end

  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <%!-- Hero --%>
      <div class="hero min-h-[60vh]">
        <div class="hero-content text-center">
          <div class="max-w-2xl">
            <h1 class="text-5xl font-extrabold tracking-tight">
              不再手动刷新招聘网站。<br />
              <span class="text-primary">让机会主动找上你。</span>
            </h1>
            <p class="py-6 text-lg opacity-70">
              Scout 每隔几分钟自动监控 {@company_count}+ 家公司的招聘页面，第一时间推送新职位
              —— 比各大招聘平台快数小时。
            </p>
            <div class="flex justify-center gap-4">
              <.link navigate={~p"/jobs"} class="btn btn-primary btn-lg">
                浏览 {@job_count} 个职位
              </.link>
              <.link navigate={~p"/filters"} class="btn btn-outline btn-lg">
                设置提醒
              </.link>
            </div>
          </div>
        </div>
      </div>

      <%!-- Stats --%>
      <div class="stats stats-vertical lg:stats-horizontal shadow w-full">
        <div class="stat">
          <div class="stat-value text-primary">{@company_count}+</div>
          <div class="stat-desc">监控公司数</div>
        </div>
        <div class="stat">
          <div class="stat-value text-primary">&lt; 5 分钟</div>
          <div class="stat-desc">推送速度</div>
        </div>
        <div class="stat">
          <div class="stat-value text-primary">24/7</div>
          <div class="stat-desc">全天候监控</div>
        </div>
      </div>

      <%!-- How it works --%>
      <h2 class="text-2xl font-bold text-center mt-16 mb-8">Scout 如何工作</h2>
      <div class="grid grid-cols-1 md:grid-cols-3 gap-6">
        <div class="card bg-base-200">
          <div class="card-body">
            <h3 class="card-title text-primary">01 — 浏览</h3>
            <p class="opacity-70">
              无需注册，打开即看到来自顶级公司的实时职位信息。
            </p>
          </div>
        </div>
        <div class="card bg-base-200">
          <div class="card-body">
            <h3 class="card-title text-primary">02 — 筛选</h3>
            <p class="opacity-70">
              一次性设置职位、地点和偏好，匹配的职位自动推送到你。
            </p>
          </div>
        </div>
        <div class="card bg-base-200">
          <div class="card-body">
            <h3 class="card-title text-primary">03 — 率先投递</h3>
            <p class="opacity-70">
              职位上线后数分钟内收到提醒，抢在第一波完成投递。
            </p>
          </div>
        </div>
      </div>

      <%!-- CTA --%>
      <div class="card bg-base-200 mt-16">
        <div class="card-body items-center text-center">
          <h2 class="card-title text-2xl">准备好抢占先机了吗？</h2>
          <p class="opacity-70">60 秒完成筛选设置，从此不再错过任何职位。</p>
          <div class="card-actions mt-4">
            <.link navigate={~p"/filters"} class="btn btn-primary">免费开始</.link>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end
end

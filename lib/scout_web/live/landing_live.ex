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
              Stop refreshing job boards.<br />
              <span class="text-primary">Start getting interviews.</span>
            </h1>
            <p class="py-6 text-lg opacity-70">
              Scout monitors {@company_count}+ career pages every few minutes and alerts you the moment
              a new role goes live — hours before LinkedIn shows it.
            </p>
            <div class="flex justify-center gap-4">
              <.link navigate={~p"/jobs"} class="btn btn-primary btn-lg">
                Browse {@job_count} Jobs
              </.link>
              <.link navigate={~p"/filters"} class="btn btn-outline btn-lg">
                Set Up Alerts
              </.link>
            </div>
          </div>
        </div>
      </div>

      <%!-- Stats --%>
      <div class="stats stats-vertical lg:stats-horizontal shadow w-full">
        <div class="stat">
          <div class="stat-value text-primary">{@company_count}+</div>
          <div class="stat-desc">Companies Monitored</div>
        </div>
        <div class="stat">
          <div class="stat-value text-primary">&lt; 5 min</div>
          <div class="stat-desc">Alert Speed</div>
        </div>
        <div class="stat">
          <div class="stat-value text-primary">24/7</div>
          <div class="stat-desc">Monitoring</div>
        </div>
      </div>

      <%!-- How it works --%>
      <h2 class="text-2xl font-bold text-center mt-16 mb-8">How Scout Works</h2>
      <div class="grid grid-cols-1 md:grid-cols-3 gap-6">
        <div class="card bg-base-200">
          <div class="card-body">
            <h3 class="card-title text-primary">01 — Browse</h3>
            <p class="opacity-70">
              No signup needed. See real-time jobs from top companies the moment you open Scout.
            </p>
          </div>
        </div>
        <div class="card bg-base-200">
          <div class="card-body">
            <h3 class="card-title text-primary">02 — Filter</h3>
            <p class="opacity-70">
              Set your role, location, and preferences once. Jobs that match come to you automatically.
            </p>
          </div>
        </div>
        <div class="card bg-base-200">
          <div class="card-body">
            <h3 class="card-title text-primary">03 — Apply First</h3>
            <p class="opacity-70">
              Get alerts within minutes of a posting going live. Apply before the first wave.
            </p>
          </div>
        </div>
      </div>

      <%!-- CTA --%>
      <div class="card bg-base-200 mt-16">
        <div class="card-body items-center text-center">
          <h2 class="card-title text-2xl">Ready to be first?</h2>
          <p class="opacity-70">Set up your filters in 60 seconds and never miss a job again.</p>
          <div class="card-actions mt-4">
            <.link navigate={~p"/filters"} class="btn btn-primary">Get Started Free</.link>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end
end

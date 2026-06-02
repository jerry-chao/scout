defmodule Scout.Crawler.Scheduler do
  use GenServer

  @default_interval :timer.minutes(5)

  def start_link(opts), do: GenServer.start_link(__MODULE__, opts, name: __MODULE__)

  @impl true
  def init(_opts) do
    schedule()
    {:ok, %{}}
  end

  @impl true
  def handle_info(:crawl, state) do
    schedule()
    crawl_all()
    {:noreply, state}
  end

  defp schedule do
    interval = Application.get_env(:scout, :crawl_interval, @default_interval)
    Process.send_after(self(), :crawl, interval)
  end

  defp crawl_all do
    Scout.Jobs.list_companies()
    |> Enum.each(fn company ->
      Task.Supervisor.async_nolink(Scout.CrawlTaskSupervisor, fn ->
        case Scout.Crawler.Scraper.scrape_company(company) do
          {:ok, [_ | _] = jobs} ->
            Phoenix.PubSub.broadcast(Scout.PubSub, "jobs", {:new_jobs, jobs})

          _ ->
            :ok
        end
      end)
    end)
  end
end

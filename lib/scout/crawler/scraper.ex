defmodule Scout.Crawler.Scraper do
  alias Scout.Crawler.Parsers.{Greenhouse, Generic, Beisen}

  def scrape_company(%{ats_type: "beisen"} = company) do
    try do
      Beisen.scrape(company)
    rescue
      e -> {:error, Exception.message(e)}
    end
  end

  def scrape_company(company) do
    try do
      case Req.get(company.careers_url) do
        {:ok, %{status: 200, body: html}} when is_binary(html) ->
          doc = LazyHTML.from_document(html)
          jobs = parse(company.ats_type, doc, company)
          {:ok, jobs}

        {:ok, %{status: status}} ->
          {:error, {:http, status}}

        {:error, reason} ->
          {:error, reason}
      end
    rescue
      e -> {:error, Exception.message(e)}
    end
  end

  defp parse("greenhouse", doc, company), do: Greenhouse.parse(doc, company)
  defp parse(_, doc, company), do: Generic.parse(doc, company)
end

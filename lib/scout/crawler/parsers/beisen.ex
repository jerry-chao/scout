defmodule Scout.Crawler.Parsers.Beisen do
  @moduledoc """
  Parser for Beisen (北森) ATS career pages.

  Beisen powers many Chinese company career sites under the *.zhiye.com domain.
  Jobs are fetched via a JSON API instead of HTML parsing.

  The `careers_url` should be the human-readable jobs page, e.g.:
    https://glxiaozhao.zhiye.com/campus/jobs
    https://glxiaozhao.zhiye.com/social/jobs

  The category is derived from the URL path:
    campus → "2", social → "1", intern → "3"
  """

  @page_size 50

  @display_fields [
    "LocId",
    "Org",
    "PostDate",
    "Salary",
    "Degree",
    "ClassificationOne"
  ]

  @category_map %{
    "campus" => "2",
    "social" => "1",
    "intern" => "3"
  }

  def scrape(company) do
    uri = URI.parse(company.careers_url)
    base_url = "#{uri.scheme}://#{uri.host}"
    category = category_from_path(uri.path)
    api_url = "#{base_url}/api/Jobad/GetJobAdPageList"

    fetch_all(api_url, category, company, 0, [])
  end

  defp category_from_path(path) do
    path
    |> String.split("/", trim: true)
    |> Enum.find_value("2", &Map.get(@category_map, &1))
  end

  defp fetch_all(api_url, category, company, page_index, acc) do
    body = %{
      "PageIndex" => page_index,
      "PageSize" => @page_size,
      "Category" => [category],
      "KeyWords" => "",
      "SpecialType" => 0,
      "PortalId" => "",
      "DisplayFields" => @display_fields
    }

    headers = [
      {"langtype", "zh_CN"},
      {"x-requested-with", "xmlhttprequest"}
    ]

    case Req.post(api_url, json: body, headers: headers) do
      {:ok, %{status: 200, body: %{"Code" => 200, "Data" => data, "Count" => total}}}
      when is_list(data) ->
        jobs = Enum.map(data, &parse_job(&1, company))
        all_jobs = acc ++ jobs
        fetched = page_index * @page_size + length(data)

        if fetched < total and length(data) == @page_size do
          fetch_all(api_url, category, company, page_index + 1, all_jobs)
        else
          {:ok, all_jobs}
        end

      {:ok, %{status: status}} ->
        {:error, {:http, status}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp parse_job(raw, company) do
    uri = URI.parse(company.careers_url)
    base_url = "#{uri.scheme}://#{uri.host}"
    path_prefix = uri.path |> String.replace_trailing("/jobs", "")
    job_id = raw["JobAdId"]

    %{
      title: raw["JobAdName"] || "",
      url: "#{base_url}#{path_prefix}/jobs/#{job_id}",
      company_id: company.id,
      external_id: to_string(job_id),
      location: raw["LocNames"] |> List.wrap() |> Enum.join(", "),
      description: build_description(raw),
      discovered_at: parse_date(raw["PostDate"])
    }
  end

  defp build_description(raw) do
    [
      labeled("部门", raw["Org"]),
      labeled("学历", raw["Degree"]),
      labeled("薪资", raw["Salary"]),
      labeled("职责", raw["Duty"]),
      labeled("要求", raw["Require"])
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join("\n\n")
  end

  defp labeled(_label, val) when val in [nil, ""], do: nil
  defp labeled(label, val), do: "#{label}:\n#{val}"

  defp parse_date(nil), do: DateTime.utc_now()

  defp parse_date(date_str) do
    case NaiveDateTime.from_iso8601(date_str) do
      {:ok, ndt} -> DateTime.from_naive!(ndt, "Etc/UTC")
      _ -> DateTime.utc_now()
    end
  end
end

defmodule Scout.Crawler.Parsers.Generic do
  @keywords ~w(job career position apply opening vacancy)

  def parse(doc, company) do
    doc
    |> LazyHTML.query("a")
    |> Enum.filter(&job_link?/1)
    |> Enum.map(fn link ->
      href = LazyHTML.attribute(link, "href") |> List.first("")
      %{
        title: LazyHTML.text(link) |> String.trim(),
        url: resolve_url(href, company.careers_url),
        company_id: company.id
      }
    end)
    |> Enum.reject(&(&1.title == ""))
  end

  defp job_link?(link) do
    text = LazyHTML.text(link) |> String.downcase()
    href = (LazyHTML.attribute(link, "href") |> List.first("")) |> String.downcase()
    Enum.any?(@keywords, &(String.contains?(text, &1) or String.contains?(href, &1)))
  end

  defp resolve_url("/" <> _ = path, base), do: URI.merge(base, path) |> to_string()
  defp resolve_url(url, _base), do: url
end

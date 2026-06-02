defmodule Scout.Crawler.Parsers.Greenhouse do
  def parse(doc, company) do
    doc
    |> LazyHTML.query(".opening")
    |> Enum.flat_map(fn opening ->
      links = LazyHTML.query(opening, "a")
      locations = LazyHTML.query(opening, ".location")

      case {Enum.to_list(links), Enum.to_list(locations)} do
        {[_ | _], [_ | _]} ->
          href = LazyHTML.attribute(links, "href") |> List.first("")
          external_id = href |> String.split("/") |> List.last()

          [
            %{
              title: Enum.map(links, &LazyHTML.text/1) |> List.first("") |> String.trim(),
              location: Enum.map(locations, &LazyHTML.text/1) |> List.first("") |> String.trim(),
              url: resolve_url(href, company.careers_url),
              external_id: external_id,
              company_id: company.id
            }
          ]

        _ ->
          []
      end
    end)
  end

  defp resolve_url("/" <> _ = path, base), do: URI.merge(base, path) |> to_string()
  defp resolve_url(url, _base), do: url
end

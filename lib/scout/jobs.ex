defmodule Scout.Jobs do
  import Ecto.Query
  alias Scout.Repo
  alias Scout.Jobs.{Company, Job}

  def list_jobs(params \\ %{}) do
    per_page = Map.get(params, :per_page, 50)
    page = Map.get(params, :page, 1)

    Job
    |> filter_jobs(params)
    |> order_by(desc: :discovered_at)
    |> limit(^per_page)
    |> offset(^((page - 1) * per_page))
    |> preload(:company)
    |> Repo.all()
  end

  def count_jobs(params \\ %{}) do
    Job
    |> filter_jobs(params)
    |> Repo.aggregate(:count)
  end

  def last_discovered_at do
    Job
    |> order_by(desc: :discovered_at)
    |> limit(1)
    |> select([j], j.discovered_at)
    |> Repo.one()
  end

  defp filter_jobs(query, params) do
    Enum.reduce(params, query, fn
      {:title, title}, q when is_binary(title) -> where(q, [j], ilike(j.title, ^"%#{title}%"))
      {:location, loc}, q when is_binary(loc) -> where(q, [j], ilike(j.location, ^"%#{loc}%"))
      {:remote, true}, q -> where(q, [j], j.remote == true)
      {:visa_sponsorship, true}, q -> where(q, [j], j.visa_sponsorship == true)
      {:job_type, jt}, q when is_binary(jt) -> where(q, [j], j.job_type == ^jt)
      {:experience_level, el}, q when is_binary(el) -> where(q, [j], j.experience_level == ^el)
      _, q -> q
    end)
  end

  def get_job!(id), do: Repo.get!(Job, id)
  def create_job(attrs), do: %Job{} |> Job.changeset(attrs) |> Repo.insert()

  def upsert_job(attrs) do
    %Job{}
    |> Job.changeset(attrs)
    |> Repo.insert(
      on_conflict:
        {:replace,
         [
           :title,
           :url,
           :location,
           :job_type,
           :experience_level,
           :remote,
           :visa_sponsorship,
           :description,
           :discovered_at,
           :updated_at
         ]},
      conflict_target: [:company_id, :external_id]
    )
  end

  def list_companies, do: Repo.all(Company)
  def create_company(attrs), do: %Company{} |> Company.changeset(attrs) |> Repo.insert()
end

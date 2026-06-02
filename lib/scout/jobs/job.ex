defmodule Scout.Jobs.Job do
  use Ecto.Schema
  import Ecto.Changeset

  schema "jobs" do
    field :title, :string
    field :url, :string
    field :location, :string
    field :job_type, :string
    field :experience_level, :string
    field :remote, :boolean, default: false
    field :visa_sponsorship, :boolean, default: false
    field :description, :string
    field :external_id, :string
    field :discovered_at, :utc_datetime
    belongs_to :company, Scout.Jobs.Company
    timestamps()
  end

  def changeset(job, attrs) do
    job
    |> cast(attrs, [
      :title,
      :company_id,
      :url,
      :location,
      :job_type,
      :experience_level,
      :remote,
      :visa_sponsorship,
      :description,
      :external_id,
      :discovered_at
    ])
    |> validate_required([:title, :company_id, :url])
    |> foreign_key_constraint(:company_id)
    |> unique_constraint([:company_id, :external_id])
  end
end

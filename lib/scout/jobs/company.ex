defmodule Scout.Jobs.Company do
  use Ecto.Schema
  import Ecto.Changeset

  schema "companies" do
    field :name, :string
    field :careers_url, :string
    field :ats_type, :string
    field :logo_url, :string
    has_many :jobs, Scout.Jobs.Job
    timestamps()
  end

  def changeset(company, attrs) do
    company
    |> cast(attrs, [:name, :careers_url, :ats_type, :logo_url])
    |> validate_required([:name, :careers_url])
    |> unique_constraint(:name)
  end
end

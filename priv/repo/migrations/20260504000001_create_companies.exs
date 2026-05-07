defmodule Scout.Repo.Migrations.CreateCompanies do
  use Ecto.Migration

  def change do
    create table(:companies) do
      add :name, :string, null: false
      add :careers_url, :string, null: false
      add :ats_type, :string
      add :logo_url, :string

      timestamps()
    end

    create unique_index(:companies, [:name])
  end
end

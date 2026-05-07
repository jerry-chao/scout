defmodule Scout.Repo.Migrations.CreateJobs do
  use Ecto.Migration

  def change do
    create table(:jobs) do
      add :title, :string, null: false
      add :company_id, references(:companies, on_delete: :delete_all), null: false
      add :url, :string, null: false
      add :location, :string
      add :job_type, :string
      add :experience_level, :string
      add :remote, :boolean, default: false
      add :visa_sponsorship, :boolean, default: false
      add :description, :text
      add :external_id, :string
      add :discovered_at, :utc_datetime

      timestamps()
    end

    create unique_index(:jobs, [:company_id, :external_id])
    create index(:jobs, [:discovered_at])
  end
end

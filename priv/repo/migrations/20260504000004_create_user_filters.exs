defmodule Scout.Repo.Migrations.CreateUserFilters do
  use Ecto.Migration

  def change do
    create table(:user_filters) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :name, :string, null: false
      add :roles, {:array, :string}, default: []
      add :locations, {:array, :string}, default: []
      add :job_types, {:array, :string}, default: []
      add :experience_levels, {:array, :string}, default: []
      add :remote_only, :boolean, default: false
      add :visa_sponsorship, :boolean, default: false
      add :active, :boolean, default: true

      timestamps()
    end

    create index(:user_filters, [:user_id])
  end
end

defmodule Scout.Accounts.UserFilter do
  use Ecto.Schema
  import Ecto.Changeset

  schema "user_filters" do
    field :name, :string
    field :roles, {:array, :string}, default: []
    field :locations, {:array, :string}, default: []
    field :job_types, {:array, :string}, default: []
    field :experience_levels, {:array, :string}, default: []
    field :remote_only, :boolean, default: false
    field :visa_sponsorship, :boolean, default: false
    field :active, :boolean, default: true
    belongs_to :user, Scout.Accounts.User
    timestamps()
  end

  def changeset(filter, attrs) do
    filter
    |> cast(attrs, [
      :user_id,
      :name,
      :roles,
      :locations,
      :job_types,
      :experience_levels,
      :remote_only,
      :visa_sponsorship,
      :active
    ])
    |> validate_required([:user_id, :name])
    |> foreign_key_constraint(:user_id)
  end
end

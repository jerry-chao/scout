defmodule Scout.Accounts do
  import Ecto.Query
  alias Scout.Repo
  alias Scout.Accounts.{User, UserFilter}

  def get_or_create_user(attrs) do
    case Repo.get_by(User, email: attrs[:email] || attrs["email"]) do
      nil -> %User{} |> User.changeset(attrs) |> Repo.insert()
      user -> {:ok, user}
    end
  end

  def list_user_filters(user_id) do
    UserFilter |> where(user_id: ^user_id) |> Repo.all()
  end

  def create_user_filter(attrs), do: %UserFilter{} |> UserFilter.changeset(attrs) |> Repo.insert()

  def update_user_filter(%UserFilter{} = filter, attrs),
    do: filter |> UserFilter.changeset(attrs) |> Repo.update()

  def delete_user_filter(%UserFilter{} = filter), do: Repo.delete(filter)
end

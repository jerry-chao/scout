defmodule ScoutWeb.PageController do
  use ScoutWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end

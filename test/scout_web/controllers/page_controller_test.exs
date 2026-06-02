defmodule ScoutWeb.PageControllerTest do
  use ScoutWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "Stop refreshing job boards"
  end
end

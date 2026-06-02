defmodule ScoutWeb.PageControllerTest do
  use ScoutWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert html_response(conn, 200) =~ "不再手动刷新招聘网站"
  end
end

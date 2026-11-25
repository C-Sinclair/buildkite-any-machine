defmodule ShelfWeb.PageController do
  use ShelfWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end

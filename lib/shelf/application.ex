defmodule Shelf.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      ShelfWeb.Telemetry,
      Shelf.Repo,
      {DNSCluster, query: Application.get_env(:shelf, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Shelf.PubSub},
      # Start a worker by calling: Shelf.Worker.start_link(arg)
      # {Shelf.Worker, arg},
      # Start to serve requests, typically the last entry
      ShelfWeb.Endpoint
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Shelf.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    ShelfWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end

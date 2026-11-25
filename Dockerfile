# Toolchain only: the checkout is mounted at /app by docker-compose.yml.
FROM hexpm/elixir:1.20.4-erlang-28.5.0.8-debian-trixie-20261027-slim

RUN apt-get update \
  && apt-get install -y --no-install-recommends build-essential ca-certificates git \
  && rm -rf /var/lib/apt/lists/*

RUN mix local.hex --force && mix local.rebar --force

WORKDIR /app

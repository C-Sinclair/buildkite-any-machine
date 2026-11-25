# Shelf: Buildkite CI on any machine

Shelf is a small Phoenix and Ash app that tracks the books on a reading shelf. The app is only there to give CI something to do. This repo shows how to run Buildkite CI on your own machines:

- Buildkite hosts the pipeline, the UI and the job queue.
- `buildkite-agent` runs on any machine with Docker, polls the queue, and runs the jobs it picks up.
- Every step runs in Docker Compose, so the host needs only Docker and the agent. Elixir and Postgres live in containers.

## Tags

Each tag is one stage of the setup.

| Tag | Adds |
| --- | --- |
| `01-app` | The generated Phoenix app, the `Shelf.Library` domain with its `Book` resource, and the tests. |
| `02-ci-image` | A toolchain-only `Dockerfile` and `docker-compose.yml` with the `app` service and `postgres:17`. |
| `03-pipeline` | `.buildkite/pipeline.yml` with format, compile, Credo, test and deploy steps. The `cache:` keys only work on Buildkite's hosted agents, and `MIX_ENV` never reaches the container, so the test step compiles everything twice. |
| `04-volumes` | The fix: `MIX_ENV` set per step, a `pre-command` hook that creates named Docker volumes for `deps` and `_build` per step, and a concurrency group per step. |

`NOTES.md` has the measured step times for `03-pipeline` and `04-volumes`.

## Run the checks locally

With Elixir and a local Postgres:

```sh
mix setup
mix test
```

With only Docker, on `02-ci-image` or `03-pipeline`:

```sh
docker compose run --rm app sh -c "mix deps.get && mix test"
```

From `04-volumes` on, `docker-compose.yml` mounts external volumes, so create them first. Without `BUILDKITE_STEP_KEY` the volumes are named `shelf-deps-local` and `shelf-build-local`.

```sh
BUILDKITE_STEP_KEY=local .buildkite/hooks/pre-command
MIX_ENV=test docker compose run --rm app sh -c "mix deps.get && mix test"
```

## Run an agent for this pipeline

In Buildkite, create a cluster with a `default` queue and a pipeline for this repo in that cluster. The pipeline's only step in the UI uploads the real steps from the repo:

```yaml
steps:
  - command: buildkite-agent pipeline upload
```

Add a cluster secret named `DEPLOY_TOKEN` for the deploy step.

Install the agent on a Mac with Homebrew:

```sh
brew install buildkite/buildkite/buildkite-agent
```

If Homebrew refuses to install from the tap, trust the formula and install again:

```sh
brew trust --formula buildkite/buildkite/buildkite-agent@3
```

Edit the agent config at `$(brew --prefix)/etc/buildkite-agent/buildkite-agent.cfg`. Leave the `token` line commented out, because the token comes from 1Password at start-up.

```ini
# token=""
name="%hostname-%spawn"
tags="queue=default"
spawn=2
build-path="/Users/you/.buildkite-agent/builds"
```

- `tags="queue=default"` matches `agents: queue: default` on every step in the pipeline.
- `spawn=2` starts two workers, so the machine runs two jobs at once.
- `name="%hostname-%spawn"` names the workers after the host and their spawn index, for example `laptop-1` and `laptop-2`.
- `build-path` sits under the home directory because Docker Desktop shares `/Users` with containers by default and does not share `/opt/homebrew`. The bind mount of the checkout fails if the build path is not shared.

Start the agent with the token injected by the 1Password CLI. Replace the secret reference with your own item:

```sh
BUILDKITE_AGENT_TOKEN="op://Private/buildkite-agent/token" \
  op run -- buildkite-agent start --config "$(brew --prefix)/etc/buildkite-agent/buildkite-agent.cfg"
```

The two workers appear on the cluster's Agents page. To add capacity, start the agent on another machine with the same token and the same `queue=default` tag. The pipeline does not change.

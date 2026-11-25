# Step timings

These numbers simulate one CI job per stage on a local machine, without a Buildkite account. `git clean -ffxdq` stands in for the agent's clean checkout between builds, and `docker compose down` stops Postgres between runs, as the docker-compose plugin does at the end of a job. Each command is the step's `command` from `.buildkite/pipeline.yml`, run through the same `app` service the plugin runs.

Machine: Apple Silicon Mac, Docker Desktop 29.4.3 with 10 CPUs and 8 GB for the VM. CI image `hexpm/elixir:1.20.4-erlang-28.5.0.8-debian-trixie-20261027-slim`, already built. Measured on 2026-11-25.

Other Buildkite jobs were running on the same Docker host during these runs, with a load average between 18 and 34. The cold numbers vary by a minute or more between runs because of that. Re-measure on an idle machine before quoting a cold number in the video. The warm numbers are small enough that the load does not change the story.

## Cold: tag `03-pipeline`

`MIX_ENV` is not passed into the container, and the `cache:` keys do nothing outside Buildkite's hosted agents.

```sh
git checkout 03-pipeline
docker compose down
git clean -ffxdq
time docker compose run --rm app sh -c "mix deps.get && mix compile --warnings-as-errors"

docker compose down
git clean -ffxdq
time docker compose run --rm app sh -c "mix deps.get && mix compile && mix test"
```

| Step | Wall clock |
| --- | --- |
| Compile | 53.3 s |
| Test | 128.7 s |

The test step log shows every dependency compiled twice. `mix compile` runs in `dev` because the container has no `MIX_ENV`, and `mix test` then compiles the whole tree again in `test`. The log has two `Compiling 663 files (.ex)` lines, for example, one per environment.

## Warm: tag `04-volumes`

`MIX_ENV=test` is set on every step, and `deps` and `_build` live in named volumes created by `.buildkite/hooks/pre-command`.

```sh
git checkout 04-volumes
export MIX_ENV=test

export BUILDKITE_STEP_KEY=compile
.buildkite/hooks/pre-command
git clean -ffxdq
docker compose run --rm app sh -c "mix deps.get && mix compile --warnings-as-errors"
docker compose down
git clean -ffxdq
time docker compose run --rm app sh -c "mix deps.get && mix compile --warnings-as-errors"

export BUILDKITE_STEP_KEY=test
.buildkite/hooks/pre-command
git clean -ffxdq
docker compose run --rm app sh -c "mix deps.get && mix compile && mix test"
docker compose down
git clean -ffxdq
time docker compose run --rm app sh -c "mix deps.get && mix compile && mix test"
```

| Step | First run, empty volumes | Warm run |
| --- | --- | --- |
| Compile | 78.6 s | 7.8 s |
| Test | 125.2 s | 10.4 s |

The first run with empty volumes is a cold build in the `test` environment. It compiles once, but the host load during that run hid the saving. A third run with fresh volumes took 220 s, with 198 s of that in `mix compile`, which shows how much the load moved these numbers. The warm runs fetch no packages and compile nothing, so what remains is container start-up, Postgres start-up, `ash.setup` and the 11 tests.

## Before and after for the video

| Step | `03-pipeline` | `04-volumes`, warm |
| --- | --- | --- |
| Compile | 53.3 s | 7.8 s |
| Test | 128.7 s | 10.4 s |

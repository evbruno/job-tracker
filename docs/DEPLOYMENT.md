# Deployment Guide

This document describes how to build, configure, run, monitor, back up, and
restore the Job Tracker in production.

The application is a Phoenix release backed by PostgreSQL. Configure
`DATABASE_URL` to a reachable PostgreSQL database; the app can scale independently
of the database. Use a managed PostgreSQL service or operate a separately
maintained PostgreSQL server.

## Scope and status

Implemented and verified locally:

- Production release build (`MIX_ENV=prod mix release`) and boot.
- PostgreSQL migrations and application queries.
- HTTPS enforcement, HSTS, and secure/HttpOnly/SameSite cookies.
- `/health` liveness/readiness endpoint.
- PostgreSQL backup and restore procedures are operator-managed.
- Hardened multi-stage Dockerfile running as a non-root user.
- GitHub Actions CI for formatting, compilation, Credo, and tests.
- End-to-end workflow test.
- Case-insensitive matching and uniqueness use functional `lower(...)` indexes.

Operator-only work that cannot be completed from this repository:

- DNS, a real domain, and a TLS certificate.
- Provisioning and permissions for the production persistent volume.
- Real production host names and secrets.
- External monitoring/alerting and log aggregation.
- Scheduled, off-site, encrypted backups and retention policy.
- The actual deploy step (no cloud credentials or target are stored here).

These are called out again in [Operator checklist](#operator-checklist).

## Prerequisites

- Elixir 1.20.5 / Erlang OTP 28 (pinned in `.tool-versions`).
- PostgreSQL server/database and credentials, supplied through `DATABASE_URL`.
- Docker if you deploy the provided image.
- A TLS-terminating load balancer or reverse proxy, or certificate files for
  the endpoint.

## Environment variables

| Variable | Required | Default | Purpose |
|---|---|---|---|
| `SECRET_KEY_BASE` | Yes (prod) | none — boot fails | Signs cookies and other secrets. Generate with `mix phx.gen.secret`. |
| `DATABASE_URL` | Yes (prod) | none — boot fails | PostgreSQL connection URL. Store credentials in a secret manager. |
| `PHX_HOST` | Recommended | `jobs.bruno.api.br` | Public host used for URL generation and HSTS. |
| `MCP_OAUTH_ISSUER_URL` | No | `https://$PHX_HOST` in production; `http://localhost:$PORT/` in development | Exact OAuth issuer identifier advertised in authorization-server metadata. Set this when the externally visible issuer differs from the default. |
| `MCP_RESOURCE_URL` | No | `https://$PHX_HOST/mcp` | Canonical OAuth audience identifier for the publicly reachable MCP endpoint. Set this when the public URL differs from this default. |
| `PORT` | No | `4000` | HTTP listen port inside the container/host; in development it also determines the default OAuth issuer and MCP resource URL. |
| `POOL_SIZE` | No | `10` | Ecto/PostgreSQL connection pool size per application instance. |
| `PHX_SERVER` | Set by `bin/server` | unset | Starts the HTTP server in a release. |
| `DNS_CLUSTER_QUERY` | No | unset | Optional clustering; leave unset for a single node. |

Never commit `SECRET_KEY_BASE` or any `.env` file. `.env*` and database files are
gitignored. Inject secrets through the platform's secret manager.

## Build a release

```sh
export MIX_ENV=prod
mix deps.get --only prod
mix assets.deploy
mix release
```

The release is written to `_build/prod/rel/track_my_job_ex`. `mix assets.deploy`
must run before `mix release` so `priv/static/cache_manifest.json` exists;
otherwise the release logs a static-asset warm-up warning.

Run migrations before starting the new release:

```sh
bin/migrate
```

`bin/migrate` invokes `TrackMyJobEx.Release.migrate/1`, which runs all pending
Ecto migrations. It uses the same runtime environment variables as the server
(`SECRET_KEY_BASE`, `DATABASE_URL`, and so on). The release does **not**
auto-migrate on boot, so migrations are an explicit deploy step.

Start the server:

```sh
SECRET_KEY_BASE="$(mix phx.gen.secret)" \
DATABASE_URL="$DATABASE_URL" \
PHX_HOST=jobs.bruno.api.br \
PORT=4000 \
bin/server
```

`bin/server` sets `PHX_SERVER=true` and starts the release.

## Docker

Build and run:

```sh
docker build -t job-tracker:$(git rev-parse --short HEAD) .

docker run -d --name job-tracker \
  -p 4000:4000 \
  -e SECRET_KEY_BASE="$SECRET_KEY_BASE" \
  -e PHX_HOST=jobs.bruno.api.br \
  -e DATABASE_URL="$DATABASE_URL" \
  job-tracker:$(git rev-parse --short HEAD)
```

The image runs as `nobody` (UID 65534) and uses `tini` as PID 1.

Run migrations as a one-off container with the same database environment, before
replacing the running container:

```sh
docker run --rm \
  -e SECRET_KEY_BASE="$SECRET_KEY_BASE" \
  -e DATABASE_URL="$DATABASE_URL" \
  job-tracker:$(git rev-parse --short HEAD) \
  /app/bin/migrate
```

Run PostgreSQL migrations before starting the new instance. Back up the database
first and use the database provider's restore procedure if rollback is needed.

## PostgreSQL

- Store `DATABASE_URL` as a secret and restrict network access to application
  hosts.
- Schedule encrypted backups with retention and periodically test restores.
- Set `POOL_SIZE` according to the database connection limit and application
  instance count.

The Makefile provides operator commands for the PostgreSQL container:

```sh
make db-backup
make db-restore DUMP=/pg-data-bkp/jobtracker-YYYYMMDDTHHMMSSZ.dump
```

`db-backup` writes a custom-format dump under `/pg-data-bkp` using the
`jobtracker_backup` read-only role and verifies the archive can be listed.
Override `BACKUP_DIR`, `PG_CONTAINER`, or `PG_DATABASE` as needed. `db-restore`
validates the dump, creates the `jobtracker` restore role if needed, ensures it
can log in, and replaces `RESTORE_DB` (default `jobtracker-staging`) with the
restored database owned by that role. Existing data in `RESTORE_DB` is
destroyed; choose a separate `RESTORE_DB` to preserve it. The restore skips
source ownership and privilege grants. Restored data is production data, so
secure the target and backup files accordingly.

## HTTPS

Production enforces HTTPS through `force_ssl` in `config/prod.exs`:

- Requests with `X-Forwarded-Proto: https` are treated as secure.
- Plain HTTP requests are redirected to HTTPS (except `/health` and localhost).
- HSTS is enabled for one year (`max-age=31536000`).
- Session and remember-me cookies use `Secure`, `HttpOnly`, and `SameSite=Lax`
  in production.

Terminate TLS at a trusted load balancer or reverse proxy and forward
`X-Forwarded-Proto`, `X-Forwarded-For`, and `Host`. Do not expose port 4000
directly to the internet. Alternatively, configure `https:` in
`config/runtime.exs` with certificate paths and keep the proxy out of the path.

The `/health` path is excluded from HTTPS redirects so private-network health
checks can use plain HTTP. It returns no application data.

OAuth discovery and callbacks require the public HTTPS host to be reachable.
Configure `PHX_HOST` before deployment and set `MCP_RESOURCE_URL` to the exact
URL clients use for `/mcp` if a proxy publishes a different path or host. Run
`bin/migrate` before starting the release to create the OAuth client, code, and
token tables.

## Health and monitoring

`GET /health` returns:

- `200 ok` when `SELECT 1` succeeds against PostgreSQL.
- `503 unavailable` when the database cannot answer.

Use it for load-balancer health checks and external uptime monitoring. It is
unauthenticated by design and must not expose tenant data.

Application logs are single-line events at `:info` with `:request_id` metadata.
Ecto query logging is `:debug`, so SQL text and bound parameters are not emitted
at the production level. Do not lower the production log level. Forward logs to
the platform's log aggregation; configure retention and alerting there.

Recommended alerts (operator-side):

- `/health` non-200 for more than one check interval.
- Release restart loop or BEAM crash.
- Disk usage on the data volume above 80%.
- Backup job failure or missing recent backup.
- TLS certificate expiry within 30 days.

## Legacy SQLite backups and import

The backup and restore scripts below apply only to the existing SQLite source
database. New production backups must use PostgreSQL's backup facility.

Use the online SQLite backup API, not a raw file copy, so WAL contents are
captured consistently while the application is running.

### Script

`scripts/backup_sqlite.sh` uses `sqlite3 .backup`, runs `PRAGMA integrity_check`,
checkpoints the copy, and writes a single self-contained file.

```sh
DATABASE_PATH=/data/track_my_job_ex/track_my_job_ex.db \
BACKUP_DIR=/data/backups \
./scripts/backup_sqlite.sh
```

Output:

```text
Backup written to /data/backups/track_my_job_ex.db-20261116T173353Z.db
integrity_check: ok
```

The script defaults to `$DATABASE_PATH`, then `./track_my_job_ex_dev.db`, and to
`./backups`. The backup directory is gitignored.

### Scheduling

Run hourly (or at the cadence required by your recovery point objective) from
cron or the platform scheduler. Example crontab entry on the host:

```cron
0 * * * * cd /srv/job-tracker && DATABASE_PATH=/data/track_my_job_ex/track_my_job_ex.db BACKUP_DIR=/data/backups ./scripts/backup_sqlite.sh >> /var/log/job-tracker-backup.log 2>&1
```

Backups contain personal data. Encrypt them at rest and copy them off the
application host. Off-site storage, encryption keys, and retention are
operator responsibilities. A common policy is hourly local backups, daily
off-site copies, and 30-day retention, but choose based on your requirements.

### Verified restore

A restore was performed from a seeded database to a separate target. Row counts
matched (users=1, applications=1, history=1, tags=1, tag links=1, statuses=13)
and the schema matched. `PRAGMA integrity_check` returned `ok` for both the
backup and the restored copy.

Restore procedure:

1. Stop the application (or put it in maintenance mode) so nothing writes.
2. Optionally keep the current database file as a safety copy.
3. Restore to the live path with `FORCE=1`:

   ```sh
   FORCE=1 DATABASE_PATH=/data/track_my_job_ex/track_my_job_ex.db \
     ./scripts/restore_sqlite.sh \
     /data/backups/track_my_job_ex.db-20261116T173353Z.db \
     /data/track_my_job_ex/track_my_job_ex.db
   ```

   Output:

   ```text
   Restored /data/backups/track_my_job_ex.db-20261116T173353Z.db to /data/track_my_job_ex/track_my_job_ex.db
   integrity_check: ok
   ```

4. Remove stale `-wal`/`-shm` sidecars for the restored path if they remain
   from the old database, then start the application.
5. Verify `/health` returns `200` and spot-check a login and application list.

Test a restore on a schedule, not only when an incident occurs. A backup that
has never been restored is unverified.

## CI pipeline

`.github/workflows/ci.yml` runs on every push and pull request:

1. Check formatting (`mix format --check-formatted`).
2. Compile with warnings as errors.
3. Run Credo strict.
4. Run the full ExUnit suite (including the end-to-end test).

The workflow uses the pinned Elixir/OTP versions and caches `deps` and
`_build`. It does not deploy. Image publishing and environment deployment should
be added by the operator behind protected branches and environment secrets.

## Tests

`test/track_my_job_ex_web/end_to_end_test.exs` drives the real router and
LiveViews with two independently authenticated connections. It covers:

- Login through the router.
- Creating an application with a company, recruiter, and inline tag.
- Default `Interested` status and initial history.
- Status change with notes and the resulting timeline.
- Pagination.
- Search, status, company, and tag filters.
- Sort-direction toggle.
- A second user being unable to see or delete the first user's record.
- Application deletion cascading to history and tag links while tags survive.

Run locally with:

```sh
mix test
```

## Rollback

Releases are immutable and versioned. To roll back:

1. Stop the current instance.
2. Start the previous image/release with the same environment.
3. If the migration is reversible and the schema must move back, run:

   ```sh
   bin/track_my_job_ex eval \
     'TrackMyJobEx.Release.rollback(TrackMyJobEx.Repo, 20261116130000)'
   ```

   Only do this when the migration is safe to reverse (the Phase 7 migration
   only adds/drops indexes). Otherwise restore the pre-deploy backup.

4. Verify `/health`, login, and the application list.

A database backup taken immediately before deploying is the safest rollback for
destructive schema changes.

## PostgreSQL configuration

`DATABASE_URL` is required in production. `POOL_SIZE` defaults to 10 per app
instance; tune it against PostgreSQL's connection limit and the number of
instances. Migrations include listing indexes and functional indexes for
case-insensitive matching and uniqueness.

## Operator checklist

Complete these outside the repository before going live:

- [ ] Point a real domain at the load balancer and provision a TLS certificate.
- [ ] Provision PostgreSQL and store `DATABASE_URL` in a secret manager.
- [ ] Store `SECRET_KEY_BASE` in a secret manager; never in Git.
- [ ] Configure `PHX_HOST=jobs.bruno.api.br`, `DATABASE_URL`, and `PORT`.
- [ ] Run `bin/migrate` and verify `/health` returns `200`.
- [ ] Confirm HTTPS redirect, HSTS, and `Secure` cookies through the real proxy.
- [ ] Schedule backups, test a restore, and configure off-site encrypted copies.
- [ ] Connect uptime monitoring and log aggregation, and set alerts.
- [ ] Add the image publish/deploy step to CI with protected environment secrets.
- [ ] Restrict network access so only the proxy reaches the app port.
- [ ] Apply OS/container image patching and review dependency advisories
      (`mix hex.audit`).

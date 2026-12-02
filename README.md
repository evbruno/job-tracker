# Job Tracker

[![Coverage Status](https://coveralls.io/repos/github/evbruno/job-tracker/badge.svg?branch=main)](https://coveralls.io/github/evbruno/job-tracker?branch=main)

Job Tracker is a multi-user web application for organising a job search. It keeps
applications, companies, recruiters, resume versions, tags, statuses, and the
full status history in one place so that every opportunity and every step of the
recruitment process can be reviewed later.

The product requirements live in [`PRODUCT.md`](PRODUCT.md), the implementation
plan and development rules live in [`TASKS.md`](TASKS.md), and the session
handoff notes live in [`SESSION.md`](SESSION.md).

## Beta UI v2

![Job Tracker beta applications — v2](docs/screenshots/beta-v2-applications.png)

V2 introduces an evergreen-and-amber palette and solid Heroicons across the
authenticated app, login, and OAuth consent. Decisions are recorded in
[`design-system/job-tracker/MASTER.md`](design-system/job-tracker/MASTER.md).
The [v1 screenshot](docs/screenshots/beta-applications.png) is retained.

## Stack

- Elixir 1.20.5 / Erlang OTP 28
- Phoenix 1.8.16 with Phoenix LiveView 1.2
- PostgreSQL through `postgrex` (SQLite remains available as a migration source)
- Tailwind CSS 4 with daisyUI 5
- ExUnit with Ecto SQL Sandbox

Versions are pinned in [`.tool-versions`](.tool-versions) for
[asdf](https://asdf-vm.com/).

## Prerequisites

- [asdf](https://asdf-vm.com/) (or matching Elixir/Erlang installations)
- A C compiler and `make` for the `exqlite` NIF
- Node.js is not required; esbuild and Tailwind are managed by Mix

Install the pinned toolchain:

```sh
asdf install
```

## Setup

```sh
mix deps.get
mix setup
```

`mix setup` fetches dependencies, creates and migrates the PostgreSQL database,
seeds demo data, and installs/builds the esbuild and Tailwind assets. Local
defaults are `postgres://postgres:postgres@localhost/track_my_job_ex_dev` and
the corresponding `_test` database; set `DATABASE_URL` to override them.

`mix ecto.setup` creates the demo account `demo@example.com` and five sample
applications. Set `DEMO_SEED_PASSWORD` to seed non-interactively; otherwise the
task prompts for a password.

## Running locally

```sh
mix phx.server
```

Then open <http://localhost:4000>. Anonymous visitors are redirected to the
login page. To run inside IEx:

```sh
iex -S mix phx.server
```

## User accounts

Public registration is disabled. Users are provisioned by an administrator with
the custom Mix task:

```sh
mix users.create alice@example.com
```

The task prompts for a password twice using hidden input where supported. For
non-interactive environments, pass the password explicitly:

```sh
mix users.create alice@example.com --password "a long password"
```

Passwords must satisfy the application changeset rules (at least 12 characters,
at most 72 bytes). Email addresses are unique case-insensitively, so creating
`ALICE@example.com` after `alice@example.com` fails. The task exits with a
non-zero status and a clear message for duplicate emails, invalid emails, short
passwords, or invalid arguments.

Log in at <http://localhost:4000/users/log-in>. Sessions use the standard
Phoenix session token lifetime. Log out from the navigation bar. Password reset,
email confirmation, magic-link login, and public registration are intentionally
unavailable in this version.

## Resumes

Resume versions are managed in the web interface at `/resumes`. To create a
simple starting resume for an existing user from the command line:

```sh
mix resumes.create alice@example.com
mix resumes.create alice@example.com --title "Backend Engineer"
```

The task prefills the resume email from the user's account and adds a short
editable body outline. The user must already exist; create the account first
with `mix users.create`.

To copy an existing SQLite installation, first make a consistent SQLite backup,
then migrate the empty PostgreSQL database and import the backup:

```sh
mix ecto.create
mix ecto.migrate
mix postgres.import_sqlite /path/to/track_my_job_ex.db
```

The import preserves IDs and all application, resume, account, session, MCP, and
OAuth data. The PostgreSQL database must be fresh except for migration-seeded
statuses; imports run transactionally and refuse to overwrite existing data.

## MCP server

The application exposes its application and resume functionality as a Model
Context Protocol (MCP) server over Streamable HTTP at `/mcp`. Authentication
supports OAuth 2.1 for interactive MCP clients and per-user personal access
tokens for existing integrations.

ChatGPT custom MCP servers can use OAuth. The server publishes protected
resource metadata at `/.well-known/oauth-protected-resource/mcp` and
authorization-server metadata at `/.well-known/oauth-authorization-server`.
It supports public-client Dynamic Client Registration and Authorization Code
with PKCE (`S256`). Users authenticate and approve access in a browser. Access
tokens are resource-bound and expire after 10 minutes; refresh tokens rotate
and expire after 30 days. The OAuth scope is `job-tracker`.

Set `PHX_HOST` to the public HTTPS hostname in production. If the canonical MCP
URL differs from `https://$PHX_HOST/mcp`, set `MCP_RESOURCE_URL` to the exact
public MCP URL. In development, the OAuth issuer and MCP resource URL follow
`PORT` (default `4000`). Set `MCP_OAUTH_ISSUER_URL` to override the issuer when
the externally visible development URL differs from `http://localhost:$PORT/`.

Create a token for an existing user:

```sh
mix mcp.tokens.create alice@example.com --name "Claude Desktop"
```

The plaintext token is printed once. Configure the MCP client with:

```json
{
  "mcpServers": {
    "job-tracker": {
      "type": "http",
      "url": "http://localhost:4000/mcp",
      "headers": {
        "Authorization": "Bearer tmj_<prefix>_<secret>"
      }
    }
  }
}
```

List and revoke tokens:

```sh
mix mcp.tokens.list alice@example.com
mix mcp.tokens.revoke alice@example.com 1
```

The endpoint exposes 17 tools: `account_get`, `applications_list`,
`applications_get`, `applications_create`, `applications_update`,
`applications_delete`, `applications_archive`, `applications_unarchive`,
`applications_change_status`, `applications_status_history`, `resumes_list`,
`resumes_get`, `resumes_create`, `resumes_update`, `resumes_delete`,
`tags_list`, and `statuses_list`. Every tool acts only on the token owner's
records; another user's identifiers are reported as not found. Browser origins
allowed to call the endpoint are configured through `MCP_ALLOWED_ORIGINS`.

## Tests

```sh
mix test
```

Run the full test suite with line coverage enabled:

```sh
mix coverage
```

The command prints per-file and total coverage and generates an HTML report at
`cover/excoveralls.html`. Coverage is informational; CI does not enforce a
minimum percentage. Coverage is a guide to test gaps rather than a measure of
test quality.

The CI workflow uploads coverage to Coveralls. Enable
[`evbruno/job-tracker` on Coveralls](https://coveralls.io/) to populate the
coverage badge at the top of this README; the workflow uses GitHub's
automatically-provided token.

Tests use ExUnit and `Ecto.Adapters.SQL.Sandbox` against PostgreSQL.

## Quality checks

```sh
mix format --check-formatted
mix credo --strict
mix precommit
```

`mix precommit` compiles with warnings as errors, removes unused dependencies,
formats the code, runs Credo in strict mode, and runs the test suite. A task is
complete only when this command passes.

## Mix task conventions

Project-specific Mix tasks live in `lib/mix/tasks/` and are namespaced by
domain (for example `mix users.create`). Tasks validate their arguments, print
clear errors on invalid or duplicate input, and are covered by tests where the
behaviour is non-trivial. `mix users.create` is the only supported way to
provision users because public registration is disabled; `mix resumes.create`
creates a simple starting resume for an existing user.

## Project layout

- `lib/track_my_job_ex/` — contexts, schemas, and application services
- `lib/track_my_job_ex_web/` — endpoint, router, LiveViews, and components
- `priv/repo/migrations/` — version-controlled Ecto migrations
- `test/` — ExUnit tests and support modules

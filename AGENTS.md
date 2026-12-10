# Job Tracker — Agent Instructions

## Read first

At the start of a session, read `SESSION.md`, then the active work in
`TASKS.md`, then `PRODUCT.md`. Before changing a feature, read its linked
specification in `docs/product/`; also read the ownership rules in
`PRODUCT.md` for user data. `PRODUCT.md` and its feature specifications define
the product; `TASKS.md` defines task order and acceptance criteria;
`SESSION.md` is the handoff, not a historical source of requirements.

## Workflow

- Isolate work from the shared/default branch. Use a worktree for substantial
  or parallel tasks and a feature branch for smaller changes. Work on one task
  at a time; do not invent features outside the product specifications.
- If the working tree contains changes you did not make, investigate and
  preserve them. Report significant ambiguities and conflicts before
  implementing.
- A task is complete only when `mix precommit` passes. Update the active task
  and handoff as appropriate. Commit one verified task group at a time using
  `Phase N.M: <description>`. Do not push, amend, or rewrite history unless
  explicitly asked to open or update a pull request; fix problems in a new
  commit.
- After opening or updating a PR, run `gh pr checks <number>` and resolve
  failures in new commits before reporting it ready.

## Tidewave guidelines

- Always use Tidewave's tools for evaluating code, querying the database, etc.
- Use `get_docs` to access documentation and `get_source_location` to find
  module/function definitions.
- Before using a function from Phoenix, LiveView, Ecto, or another dependency,
  read its docs with `get_docs`; they match the exact versions in this project.

## Ownership (never skip)

- Use `%TrackMyJobEx.Accounts.Scope{}` as the first argument to every context
  function reading or writing user-owned data. Derive the owner from
  `current_scope.user.id`, never from client input or a bare user ID. Scope
  every query, including joins and history, and treat another user's IDs as
  not found. Authentication lookups identify a user; they are not authorization
  checks for domain records.
- Do not cast a client-provided `user_id`. Validate submitted association IDs
  against the current owner. Re-fetch client-provided record IDs in LiveView
  events through scoped context functions.
- Test cross-user reads, lists, updates, deletes, and associations as
  applicable, with two independent users and separate sessions/connections.
  Reuse `ConnCase` login helpers and `AccountsFixtures`.

## Project conventions

- Phoenix contexts own business logic, LiveViews stay thin, and Ecto changesets
  validate input. Use database constraints and transactions for multi-table
  operations such as status changes with history.
- PostgreSQL/Postgrex is the application database. Use `DATABASE_URL`, never
  commit credentials, and use PostgreSQL-compatible queries and migrations.
  Use `lower(...)` functional indexes for case-insensitive uniqueness.
  `ecto_sqlite3` exists only for read-only SQLite import.
- Follow the existing router's authenticated `live_session
  :require_authenticated_user` and `:require_authenticated_user` plug for
  protected LiveViews and controllers. `phx.gen.auth` supplies
  `@current_scope`, not `@current_user`; pass it to `<Layouts.app>` and use
  `@current_scope.user` in templates. Explain route placement when adding
  routes.
- Start LiveView templates with `<Layouts.app flash={@flash}
  current_scope={@current_scope}>`. Use the project's `<.icon>` and `<.input>`
  components, `~H`/HEEx, `<.form for={@form}>` backed by `to_form`, and unique
  IDs for important controls. Do not read changesets as forms in templates.
  Use `<.link navigate>` / `<.link patch>` and `push_navigate` / `push_patch`,
  not deprecated redirect/patch helpers.
- For changing LiveView collections, use streams with `phx-update="stream"`
  and stable child IDs; reset the stream when filtering, and re-stream changed
  items when their assigns affect rendering. Small bounded collections that
  are replaced as a whole may use plain assigns.
- Keep Tailwind v4 imports already in `assets/css/app.css`. Use the existing
  `app.js`/`app.css` bundles; no raw inline template scripts or CSS `@apply`.
  Use colocated or external LiveView hooks as appropriate. For a hook owning
  its DOM, give it a unique ID and `phx-update="ignore"`.
- Use `Req` for HTTP requests. Prefer standard Elixir libraries and justify
  new dependencies. Use `Ecto.Changeset.get_field/2` for changesets, never
  struct access syntax on a changeset. Never turn untrusted text into atoms.
- Use `start_supervised!/1` for test processes and deterministic synchronization
  instead of sleeps. Test LiveViews through selectors and outcomes rather than
  brittle raw-HTML comparisons.

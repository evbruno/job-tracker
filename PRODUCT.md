# Job Tracker — Product Requirements

Job Tracker is a multi-user platform for organizing job opportunities,
tracking application status and history, managing reusable tags, and keeping
multiple resumes. Users include job seekers across professions and industries.

This file and the linked feature specifications together define **what to
build**. A feature specification has authority for its feature; this file
defines rules shared by all features. If requirements conflict, report the
conflict rather than silently choosing one. `TASKS.md` tracks work and
acceptance criteria; `SESSION.md` is only the current handoff.

## Feature specifications

- [Applications, statuses, history, listing, and materials](docs/product/applications.md)
- [Resumes, User Config, and printing](docs/product/resumes.md)
- [Tags](docs/product/tags.md)
- [Authentication, users, and administration](docs/product/authentication.md)
- [MCP access](docs/product/mcp.md)
- [Dashboard summary](docs/product/dashboard.md)

## Ownership and privacy

All user-owned resources—including applications, tags, resumes, User Config,
status history, tokens, and association rows—must be isolated by owner.
Administrators have only the explicitly described account/token privileges;
they do not gain access to another user's application or resume data.

- Every domain-data read and mutation enforces ownership on the server.
  Context functions take `%TrackMyJobEx.Accounts.Scope{}` as their first
  argument; derive ownership from `current_scope.user.id`, not a client-supplied
  user ID or a bare user ID. Do not expose unscoped getters for user data.
- Re-fetch client-provided record IDs through scoped context functions,
  including IDs submitted in LiveView events. Validate that each association
  ID belongs to the current user before linking.
- Another user's record behaves as not found, without leaking whether it
  exists. MCP PATs and OAuth tokens identify a user and derive a scope; they
  are not substitutes for domain ownership checks. OAuth tokens are bound to
  their MCP audience and client.

## Shared technical constraints

- Elixir, Phoenix LiveView, HEEx, Ecto, Tailwind CSS, and Phoenix components.
  Use MDEx to render sanitized Markdown and Phantom MCP for Streamable HTTP.
  Pin runtime versions in the repository.
- PostgreSQL via Postgrex in development, tests, and production. Configure
  production credentials with `DATABASE_URL`; never commit credentials.
  Preserve versioned migrations. SQLite is supported only as the read-only
  source for one-time `mix postgres.import_sqlite` imports.
- Use PostgreSQL-compatible queries and migrations. Case-insensitive
  uniqueness/matching uses `lower(...)` expressions and functional indexes.
  Favor database constraints, Ecto changeset validation, and short
  transactions for changes spanning multiple tables.
- Keep business logic in Phoenix contexts rather than LiveViews. Store
  timestamps in UTC; application-list timestamps use the validated
  browser-detected IANA time zone, with UTC fallback.

## Verification

Test each context's main operations. For each user-owned resource, cover
cross-user read, list, update, delete, and association attempts as applicable.
Test status/history atomicity and rollback, application filters/search/sort/
pagination, resume validation and defaults, User Config bulk-update and
cancel behavior, and MCP authentication/authorization and CRUD. Exercise
main workflows with LiveView tests. Run `mix precommit` before considering
an implementation task complete.

## Out of scope

Public registration; password reset and email confirmation; app-level login
rate limiting; email integration; scraping or automated submissions;
notifications; AI job matching; recruiter/company synchronization; native
mobile apps; custom statuses; separate company/recruiter entities; individual
status-history editing/deletion; resume attachments, server-generated/stored
PDFs, version chains/comparison or default resumes; editable time-zone
settings; confidential OAuth clients, Client ID Metadata Documents, and MCP
stdio transport. Do not add features beyond these specifications without
explicit approval.

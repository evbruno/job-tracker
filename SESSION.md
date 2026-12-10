# Job Tracker — Session Handoff

Read this file first at the start of every session, then read `TASKS.md`.
Update it before ending every session.

---

## Current State

- **2026-12-10 CI warning cleanup:** The SQLite-import integration test now
  reuses already-loaded migration modules when creating its source database,
  avoiding migration module redefinition warnings during the CI test step.
  `mix precommit` and `MIX_ENV=test mix coveralls` pass (442 tests) against
  an isolated PostgreSQL test database.
- **Current phase:** Phase 30 — User Config and Resume Field Sync.
- **Current task group:** Shared profile fields, bulk resume sync, and resume-list actions implemented on this worktree.
- **Next task:** Review the verified feature; no push.
- **Overall status:** Phases 1–30 complete on this worktree.
- **Verification:** `mix assets.build` and `mix precommit` pass (441 tests).
- **Merge commit:** `f14003b` — Phase 28 feature branch fast-forwarded into `main`.

## Assumptions Made

- 2026-12-05 — Phase 30: User Config and resumes share the same profile fields
  (email, full name, headline, phone, location, LinkedIn, GitHub, portfolio).
  Resume title and body remain resume-only content, and custom print CSS remains
  a user-level print setting rather than a per-resume field. A blank profile email
  falls back to the account email when prefilling or bulk-updating resumes because
  resume email is required. **Save and Update All Resumes** overwrites the shared
  optional resume fields, clearing them when the profile value is blank, and
  touches each resume's `updated_at`.

- 2026-12-03 — Phase 28 adds sanitized Markdown display, owner-scoped reusable
  application/resume links, User Config defaults for new resumes, guarded
  user-scoped custom print CSS, and browser Print / Save as PDF. The print view
  includes documents only, without an application/company heading. MCP returns
  stored Markdown source and field descriptions identify it as Markdown, not HTML.
- 2026-12-04 — Standalone CV printing is available from each resume's detail
  page at `/resumes/:id/print`; it renders only that owner-scoped resume, uses
  their saved custom print CSS, and invokes browser Print / Save as PDF.

- 2026-12-02 — PostgreSQL replaces SQLite for application runtime, development,
  and tests. Existing versioned migrations are retained and translated instead
  of squashing history; a one-time command copies data from a consistent,
  current-schema SQLite backup into a fresh migrated PostgreSQL database.
  Existing SQLite backup scripts remain for source-backup purposes only.
- 2026-12-02 — Local development/test defaults use the supplied
  `postgres`/`postgres` credentials. Production requires a secret `DATABASE_URL`.
  `mix ecto.setup` seeds `demo@example.com` and five sample applications; the
  password is supplied through `DEMO_SEED_PASSWORD` or a hidden prompt.
- 2026-12-02 — SQLite import replaces PostgreSQL's migration-seeded status rows
  with source statuses to preserve ids, and refuses any target containing
  application data. The import is one transaction and leaves the source file
  untouched.
- 2026-12-03 — The production hostname is `jobs.bruno.api.br`; Kamal service
  and Docker label are `job-tracker2`.
  PostgreSQL connection credentials are supplied only through the Kamal
  `DATABASE_URL` secret; PostgreSQL initialization variables are not app env.

- 2026-12-02 — Position type is one optional category with the values `Direct`,
  `Agency`, `Contract`, and `Freelance`; blank means unspecified. Agency is the
  selected label for recruitment-agency opportunities. MCP application URLs
  are generated from `TrackMyJobExWeb.Endpoint.url()` and the application id,
  using the configured public host (`PHX_HOST`) rather than request or client
  input.
- 2026-12-02 — Position fit is an optional application field with `good`,
  `moderate`, and `poor` values; blank means not rated. It is separate from
  hiring status, highlighted next to the title, filterable in the application
  list, and available through MCP create/update/read.

- 2026-12-01 — Benefits and perks are one optional plain-text application field,
  trimmed on save and shown on the application details page. The value is
  available through MCP application create/update/read operations.
- 2026-11-27 — A temporary-password user first submits current credentials,
  sees the reason on the same login page, then submits current credentials again
  with a new password and confirmation. No authenticated session is issued until
  the change succeeds.

- 2026-11-18 — Phase 8: "many versions of a resume" means many independent
  resume records, each identified by its own title. There is no parent/version
  chain, version comparison, or default/primary resume flag.
- 2026-11-18 — Phase 8: resumes reuse the existing user-owned `tags` table
  through a `resume_tags` join table rather than introducing a second tag
  vocabulary. A tag is shared across applications and resumes, and deleting it
  removes both kinds of links without deleting either record.
- 2026-11-18 — Phase 8: the email is required. `new_resume_changeset/2` sets it
  from `current_scope.user.email`; a supplied value overrides the default and an
  explicit blank value fails validation, so clearing the field cannot silently
  restore the account email.
- 2026-11-18 — Phase 8: proposed extra fields are `full_name`, `headline`,
  `phone`, and `location` (all optional), because a usable CV needs a person's
  name and contact context beyond a single email. The body is required and
  limited to 50,000 characters; the title is limited to 255.
- 2026-11-18 — Phase 8: URL fields follow the existing job-posting rule —
  absolute `http`/`https` with a host when present, stored as `NULL` when blank,
  and rendered only through `Formatters.safe_http_url/1`.
- 2026-11-18 — Phase 8: the resume list is ordered by `updated_at` descending
  with an `id` tiebreaker. It has no filters, search, or pagination; deletion is
  available from the details page through the existing confirmation modal.
- 2026-11-18 — Phase 8: linking resumes to applications, file uploads, PDF
  generation, version comparison, and default resumes are deliberately out of
  scope and recorded in `PRODUCT.md`.
- 2026-11-18 — Phase 8: `mix resumes.create EMAIL [--title TITLE]` targets an
  existing user resolved by email and creates one untagged resume with the
  default title `Simple resume` and a short editable body outline. Tags, body
  overrides, and bulk creation stay in the web interface or a future task.
- 2026-11-18 — UI refresh: the app ships one light theme. The generator's theme
  toggle, `dark` theme styles, and the inline theme script were removed. No dark
  mode or other themes were added.
- 2026-11-18 — Native `data-confirm` dialogs were replaced by server-rendered
  confirmation modals. The flows are two-step (open, then confirm) and the
  LiveView tests assert that sequence.
- 2026-11-18 — Tag filters and the application form's tag picker use checkbox
  chips. The container ids `#filter-tags` and `#application-tag-ids` are
  unchanged; checked state is asserted with `input[checked]` instead of
  `option[selected]`.
- 2026-11-18 — Status names are always rendered as text; the five colour families
  are a secondary cue only. Unknown status slugs fall back to the neutral "early"
  family.
- 2026-11-18 — The dashboard change is copy and layout only: links to
  Applications and Tags. No counts, aggregates, or new queries were added.
- 2026-11-18 — The list filter bar stays visible at every width instead of being
  collapsed behind a disclosure. This keeps filter state in the DOM and avoids
  the disclosure reopening on LiveView patches.
- 2026-11-18 — Presentation-only refactor: contexts, schemas, migrations, query
  contracts, ownership rules, and flash strings were not changed.
- 2026-11-16 — Task 7.1: Cookies use `Secure` only when `Mix.env() == :prod` so
  local development and tests can keep using HTTP.
- 2026-11-16 — Task 7.1: HSTS is one year. `/health` and localhost are excluded
  from HTTPS redirects for private health checks; the proxy must forward
  `X-Forwarded-Proto: https`.
- 2026-11-16 — Task 7.2: SQLite keeps WAL and foreign keys and adds a 5-second
  busy timeout, pool size 5, and `queue_target: 50`/`queue_interval: 1000`.
  Production runs one writer instance per database file.
- 2026-11-16 — Task 7.2: Company/recruiter filters changed from
  `lower(column) = ?` to `column = ? COLLATE NOCASE`; behavior remains an exact,
  case-insensitive match while becoming index-backed.
- 2026-11-16 — Task 7.3: `DATABASE_PATH` defaults to
  `${DATA_DIR:-/data}/track_my_job_ex/track_my_job_ex.db`. The parent directory
  is created on boot, but migrations are an explicit `bin/migrate` deploy step,
  not an automatic boot action.
- 2026-11-16 — Task 7.3: `/health` is an unauthenticated database-only check
  (`SELECT 1`). No APM dependency was added; external monitoring is documented
  as an operator integration.
- 2026-11-16 — Task 7.4: Backups use `sqlite3 .backup` scripts rather than
  Litestream, avoiding a new dependency and a sidecar process. Scheduling,
  encryption, and off-site storage are operator-only.
- 2026-11-16 — Task 7.5: The repository provides a production release, hardened
  Dockerfile, and GitHub Actions CI. It does not contain cloud credentials or an
  actual deploy target, so publishing/deploying remains operator-only.
- 2026-11-16 — Task 7.7: Operator-only items are annotated in `TASKS.md` and
  documented as blockers rather than marked as fully provisioned.
- 2026-11-16 — Task 6.1–6.7: The URL contract uses status slugs (`status=applied`)
  rather than status ids, and tag ids for tags (`tags[]=1&tags[]=2`). Invalid or
  unknown values fall back to the defaults instead of producing an error page.
- 2026-11-16 — Task 6.5: Tag ids that do not belong to the current user are
  dropped before filtering, so another user's ids never filter and never widen
  the result set.
- 2026-11-16 — Task 6.6: Sort fields are `created` (`inserted_at`) and `updated`
  (`updated_at`); the `id` tiebreaker follows the primary direction so
  pagination stays deterministic.
- 2026-11-16 — Task 6.8: Any filter or sort change resets pagination to page 1.
- 2026-11-16 — Task 6.9: The empty-state distinction is based on whether filters
  are active. With zero applications and active filters, the no-matches state is
  shown; clearing the filters reveals the "no applications yet" state.
- 2026-11-16 — Task 6.11: A page number beyond the last page is clamped to the
  last page. The requested page may remain in the URL until the next navigation.
- 2026-11-14 — Task 2.1: Used the Phoenix authentication generator with LiveView
  and the default `bcrypt` hashing library on this platform.
- 2026-11-14 — Task 2.3: Because email is out of scope for the initial version,
  the notifier, mailer, Swoosh dependency, and dev mailbox were removed rather
  than left as dead plumbing. `confirmed_at` and `sent_to` were dropped through
  a reversible migration.
- 2026-11-14 — Task 2.3: Password rules are the generator defaults: minimum 12
  characters, maximum 72 bytes for bcrypt.
- 2026-11-14 — Task 2.5: Logout is a protected controller route and redirects to
  the login page. Sessions use the generator's standard 14-day token lifetime;
  no custom session policy or remember-me UI was added.
- 2026-11-14 — Task 2.6: The Mix task accepts `--password` for non-interactive
  use and otherwise prompts twice with `:io.get_password/1` (hidden where the
  terminal supports it). Failures raise `Mix.Error`, producing a non-zero exit.
- 2026-11-14 — Task 2.9: Record-level isolation tests were deferred to Phase 3
  because applications and tags did not exist yet.
- 2026-11-14 — Task 3.1: The `statuses` table is created in the
  `create_job_applications` migration because `job_applications.status_id`
  references it and SQLite cannot add foreign keys later. The `Status` schema and
  the migration that seeds the 13 rows landed in Task 3.3.
- 2026-11-14 — Task 3.3: Statuses have no timestamps. They are global, read-only,
  and seeded by migration so dev/test/prod all receive them.
- 2026-11-14 — Task 3.4/3.7: Tag names are trimmed, limited to 50 characters,
  and unique per user via `tags_user_id_name_index`:
  `(user_id, name COLLATE NOCASE)`, created with raw SQL. Original casing is
  preserved. Tags are listed by name ascending; tie-breaking is by id.
- 2026-11-14 — Task 3.5: `ApplicationTag` has no timestamps. The association
  helpers live in `TrackMyJobEx.JobApplications`; `TrackMyJobEx.Tags` owns tag
  CRUD.
- 2026-11-14 — Task 3.9: `create_application/2` always sets `user_id` from the
  scope and `status_id` to the seeded `Interested` status, ignoring any
  client-supplied values. `job_posting_url` is trimmed and a blank value is
  stored as `NULL`. Position is also trimmed for consistency.
- 2026-11-14 — Task 3.9: URL validation uses `URI.new/1` and requires an
  `http`/`https` scheme plus a host. Invalid URLs produce a changeset error.
- 2026-11-14 — Task 3.9: `add_tag_to_application/3` rejects duplicate links with
  a changeset error (the unique join index is authoritative). Removing a missing
  link returns `{:error, :not_found}`. Both helpers return transaction tuples and
  touch the application's `updated_at`.
- 2026-11-14 — Task 3.9: `list_status_history/2` is scoped and preloads
  previous/new statuses; history is ordered by `changed_at` then id. No history
  create/update/delete API exists until Phase 5.
- 2026-11-14 — Task 3.9: Deleting a user cascades to their applications and tags
  at the database level. There is no user-deletion UI in the product.
- 2026-11-14 — Task 3.10: Cross-user access through `get_*` returns `nil`;
  through `get_*!`, `update_*`, `delete_*`, and association helpers it raises
  `Ecto.NoResultsError`, which callers must translate into "not found".
- 2026-11-16 — Task 4.2/4.8: Inline tag input is comma-separated. Existing tags
  are matched case-insensitively and reused with their original casing. Tag
  names containing commas cannot be created through this input.
- 2026-11-16 — Task 4.4: Application details show read-only status history.
  Status changes, notes, and the interactive timeline are deliberately deferred
  to Phase 5.
- 2026-11-16 — Task 4.7: Company/recruiter suggestions are de-duplicated
  case-insensitively, sorted case-insensitively, and preserve the first
  encountered casing. They are computed in the context from the current scope's
  applications only.
- 2026-11-16 — Task 4.9: The standalone tag page lists, renames, and deletes
  tags. It does not create tags standalone because PRODUCT.md only requires
  inline creation plus list/rename/delete.
- 2026-11-16 — Task 4.10: LiveViews redirect to the application list with an
  error flash when another user's application is requested, rather than exposing
  a 404 page. Context functions still return `nil`/raise as documented.
- 2026-11-16 — Task 4.10: `create_application_with_tags/4`,
  `update_application_with_tags/5`, and `set_application_tags/3` use
  `Repo.transaction/1` (not `Ecto.Multi`) to keep creation/update and tag links
  atomic.
- 2026-11-16 — Task 5.1/5.2: Verified that Phase 3 already wired statuses to
  applications/history and defaulted new applications to `Interested`, including
  ignoring client-supplied status ids. No Phase 5 changes were needed.
- 2026-11-16 — Task 5.3: `create_application/2` and
  `create_application_with_tags/4` now use `Ecto.Multi`, so the application and
  its initial `Interested` history row are committed together. The initial
  history timestamp is the application's `inserted_at`.
- 2026-11-16 — Task 5.4–5.7: Status change input is validated through a
  form-only `StatusChange` embedded schema (`status_id`, `notes`). It is not
  persisted; the context maps it onto the application update and a new history
  row inside one `Ecto.Multi` transaction.
- 2026-11-16 — Task 5.6: Status notes are trimmed and blank notes become `NULL`.
  The 2,000-character limit is enforced in the status-change and history
  changesets.
- 2026-11-16 — Task 5.9: Transactional rollback is covered both by invalid-tag
  creation failures (application, initial history, and links all roll back) and
  by a SQLite test trigger that forces a history insert failure and proves the
  application status update rolls back.
- 2026-11-16 — Task 5.9: History remains append-only; the context exposes no
  update or delete functions for individual history rows, and a test asserts that
  API surface stays closed.

## Blockers and Open Questions

Operator-only blockers (no code blocker):

- Real domain/DNS and a TLS certificate, plus load-balancer/proxy configuration.
- Provisioning the persistent volume, setting ownership to UID 65534, and
  confirming local-filesystem semantics (no NFS).
- Storing `SECRET_KEY_BASE` and other credentials in a secret manager.
- External monitoring/alerting and log aggregation.
- Scheduled, encrypted, off-site backups with retention and periodic restore
  drills.
- The actual image publish and deploy step; CI currently verifies only.

Open question: the target hosting platform is not specified, so the deployment
guide describes generic release/Docker steps and leaves platform-specific wiring
to the operator.

## Deviations from PRODUCT.md

None. If this file and PRODUCT.md conflict, PRODUCT.md wins; list the conflict here and ask.

## Next Actions

1. Await review of Phase 25 — Position Type and MCP Application URLs.
2. Operator: provision DNS/TLS, the persistent volume, and production secrets.
3. Operator: connect monitoring/log aggregation and schedule encrypted off-site
   backups; run a restore drill.
4. On the real host, run `bin/migrate`, verify `/health` returns `200`, and
   confirm the HTTPS redirect, HSTS, and `Secure` cookies through the proxy.
5. Deploy and keep one application instance per SQLite database file. Do not
   scale horizontally against a shared volume.
6. Re-run `mix precommit` after any change. Do not release until the operator
   checklist in `docs/DEPLOYMENT.md` is complete.

---

## Session Log

Add one entry per session, newest first, in this format:

### 2026-12-10

- **Done:** Addressed PR #11 feedback locally: bulk User Config saves now
  require confirmation explaining overwrite and blank-clearing behavior;
  Cancel saves neither config nor resumes. Clarified the new-resume email
  fallback hint and added confirm/cancel LiveView coverage.
- **Verification:** Focused LiveView tests pass (25 tests); `mix precommit`
  passes (442 tests) against the dedicated OPENCODE_F test database.
- **Next:** Review the local commit; do not push.

### 2026-12-05

- **Done:** Added a validated optional default email to User Config so its
  profile fields match the resume form. New resumes prefill the shared values
  from User Config, preferring the config email over the account email. Added
  **Save** and **Save and Update All Resumes** actions; the latter applies the
  shared fields to every owned resume in one transaction. Replaced resume-list
  row navigation with accessible view and print icon actions, with print linking
  directly to `/resumes/:id/print`.
- **Verification:** Focused User Config and resume tests pass (61 tests);
  `mix assets.build` and `mix precommit` pass (441 tests). Tests ran against a
  dedicated `track_my_job_ex_test_opencode_f` database because the shared test
  database already contained an `email` column in `user_configs` from another
  worktree.
- **Next:** Review the feature; no push.

### 2026-12-04

- **Done:** Set the default print font to Verdana/Geneva/sans-serif and the
  page size to A4 with 16 mm margins. Kept the resume contact links together
  on one line.
- **Verification:** `mix assets.build` and `mix precommit` pass (433 tests).
- **Next:** Remove the standalone-CV feature worktree; no push.

- **Done:** Added `make start-staging-server`, which runs Phoenix under IEx
  with the local `jobtracker-staging` database URL.
- **Verification:** `make -n start-staging-server` emits the expected IEx
  command and staging URL; `mix precommit` passes with 429 tests.
- **Next:** Review the local task commit; no push.

### 2026-12-04

- **Done:** Updated `make db-restore` to validate the dump before replacing the
  staging target, create the restore role when absent, and enable its login.
  Restored `jobtracker.dump` into `jobtracker-staging`; verified 3 users and 40
  applications. Preserved the existing Makefile builder setting and untracked
  dump file.
- **Verification:** The restore command and data-count query passed (3 users,
  40 applications); `mix precommit` passed with 429 tests. An earlier run had
  one flaky company-suggestion assertion; the rerun passed without changes.
- **Next:** Review the local fix commit; no push was performed.
- **Done:** Implemented an authenticated standalone CV print view at
  `/resumes/:id/print` and a **Print CV** action on resume details. It renders a
  single scoped resume with saved print CSS. The print header omits the resume
  title, enlarges the headline, and puts email and available profile links on
  one line; phone and location remain separate.
- **Verification:** `mix test test/track_my_job_ex_web/live/resume_print_live_test.exs`
  passes (3 tests); `mix precommit` passes (433 tests).
- **Commit:** `e7feb29236` — `Phase 29.1: Add standalone CV printing`.
- **Next:** Review the feature. No push.

### 2026-12-03

- **Done:** Ported Phase 28 CV Markdown, application materials, and User Config
  onto PostgreSQL Phase 27. Fast-forwarded the verified feature branch into
  `main` as `f14003b`. Preserved the pre-existing local Makefile change on `main`
  and reapplied it after the fast-forward.
- **Verification:** PostgreSQL migrations, `mix assets.build`, and `mix
  precommit` pass; 429 tests pass.
- **Next:** Review the merged feature. No push or deployment was performed.


### 2026-12-03

- **Done:** Added `make db-backup` and `make db-restore` for verified custom
  PostgreSQL dumps and safe restore into a new staging database. Updated the
  active Kamal host, Phoenix host fallback, allowed MCP origin, and deployment
  docs from `jobs.bruno.xyz.br` to `jobs.bruno.api.br`.
- **Verification:** `make -n db-backup`, `make -n db-restore DUMP=...`,
  `git diff --check`, and `mix precommit` pass (402 tests). Backup and restore
  commands were dry-run only; no production database operation was run.
- **Commit:** `11eba8a` — `Phase 27.11: Add PostgreSQL backup/restore targets`.
- **Next:** Review the local commit; verify DNS and Cloudflare settings before
  deploying the hostname change.

### 2026-12-02

- **Done:** Updated GitHub Actions checkout and cache actions to their Node.js
  24-compatible major versions (`actions/checkout@v5` and `actions/cache@v5`).
- **Verification:** `mix precommit` passes (402 tests). The reported deprecated
  `xref: [exclude: ...]` setting is not present in the current repository;
  `mix.exs` contains no `xref` configuration, so there was nothing to migrate
  to `elixirc_options`.
- **Commit:** Pending.
- **Next:** Re-run CI to confirm the runner warnings are cleared.

### 2026-12-02

- **Done:** Set Kamal's service and network alias, plus the Docker image service
  label, to `job-tracker2` for the separate deployment.
- **Verification:** `git diff --check` and `mix precommit` pass (402 tests).
- **Commit:** `733b5f0` — `Phase 27.8: Set distinct Kamal service identity`.
- **Next:** Verify the deployed app container's private network route to
  `infrastructure-postgres` and configure the `DATABASE_URL` secret.

### 2026-12-02

- **Done:** Updated the Kamal deployment settings to the user-provided
  `jobs.bruno.xyz.br` hostname, removed PostgreSQL container bootstrap variables
  and duplicate cleartext database URL from the app environment, and aligned the
  Docker service label with the existing Kamal service name.
- **Verification:** `mix precommit` passes (402 tests).
- **Commit:** `91acba4` — `Phase 27.6: Clean up Kamal database environment`.
- **Blockers:** Confirm that the Kamal app container can resolve and reach
  `infrastructure-postgres` on a shared/private Docker network; add the password
  to the Kamal `DATABASE_URL` secret.
- **Next:** Complete network reachability and secret provisioning before redeploy.

### 2026-12-02

- **Done:** Changed the Docker image `service` label to `job-tracker2`.
- **Verification:** `git diff --check` and `mix precommit` pass (402 tests).
- **Commit:** `2921a26` — `Phase 27.4: Set temporary Kamal service label`.
- **Next:** Align Kamal's `service` and network alias with this label before
  deploying the temporary service.

### 2026-12-02

- **Done:** Constrained Postgrex to `~> 0.23.0` instead of an unbounded
  requirement.
- **Verification:** `mix deps.get` and `mix precommit` pass; 402 tests.
- **Commit:** `80e36d7` — `Phase 27.2: Pin Postgrex compatible range`.
- **Next:** Await review.

### 2026-12-02

- **Done:** Phase 27 — switched runtime/dev/test to PostgreSQL, preserved and
  adapted the Ecto migration history, added the transactional
  `mix postgres.import_sqlite` importer, made demo seeding idempotent and wired
  into `mix ecto.setup`, configured `jobtracker2.bruno.api.br`, and updated CI,
  product, setup, deployment, and agent documentation.
- **Verification:** Local PostgreSQL migrations and `mix setup` pass. The
  SQLite importer integration test verifies relational records, id preservation,
  serial sequence advancement, and refusal to overwrite a non-empty target.
  `mix precommit` passes with 402 tests.
- **Commit:** `8c3e27b` — `Phase 27: Migrate application to PostgreSQL`.
- **Assumptions:** See the Phase 27 decisions in Assumptions Made above.
- **Blockers:** Production PostgreSQL provisioning, secret injection, source
  backup/import, DNS/TLS, and traffic cutover remain operator actions.
- **Next:** Review Phase 27; provision the production database and DNS/TLS, then
  perform a rehearsed SQLite backup/import and verified cutover.

### 2026-12-02

- **Done:** Configured ExCoveralls, switched local coverage to its HTML report,
  uploaded CI reports to Coveralls, and added the Coveralls percentage badge to
  the README. Updated the Phase 26 notes and handoff.
- **Verification:** `mix format --check-formatted` and `mix precommit` pass with
  400 tests; `mix coverage` reports 86.2% total.
- **Assumptions:** The repository needs to be enabled on Coveralls for uploaded
  results and the badge to display.
- **Blockers:** None.
- **Next:** Enable `evbruno/job-tracker` on Coveralls, then review Phase 26.

### 2026-12-02

- **Done:** Added built-in executable-line coverage via `mix coverage`, enabled
  it in CI, documented the command and module HTML reports, and retained the
  metric without setting a minimum threshold. The tutorial's partitioned LCOV
  merging was not needed because CI has a single test job.
- **Verification:** `mix format --check-formatted`, `mix coverage`, and
  `mix precommit` pass. Baseline coverage is 81.10%; 383 tests pass.
- **Assumptions:** Coverage is informational for now; no minimum percentage was
  requested.
- **Blockers:** None.
- **Next:** Review Phase 26.

### 2026-12-02

- **Done:** Phase 25 — added optional position type (`direct`, `agency`,
  `contract`, `freelance`) to application create/edit, list/details display,
  URL-backed filtering, and MCP create/update/list/get. MCP application
  responses now include an absolute `application_url` generated from the
  configured endpoint URL. Added a nullable column and scoped filter index.
- **Verification:** Migration applied in test; focused tests pass (153 tests);
  `mix precommit` passes with 383 tests.
- **Assumptions:** Position type is one optional controlled category; blank means
  unspecified. The MCP application URL uses the configured public host and is
  never derived from client-supplied input.
- **Blockers:** None.
- **Next:** Await review of Phase 25.

### 2026-12-02

- **Done:** Added a `make run` target for the Phoenix development server, with
  the existing `PORT` variable passed through to `mix phx.server`.
- **Verification:** `make -n run` and `make -n run PORT=4001` show the expected
  commands.
- **Assumptions:** Retained the existing default port (`4000`) and kept the
  existing default goal unchanged.
- **Blockers:** None.
- **Next:** Await review of Phase 25.

### 2026-12-02

- **Done:** Phase 24 — added optional position fit (`good`, `moderate`, `poor`),
  form editing, highlighted labels by the title on list/details, URL-backed
  fit filtering and active filter chips, and MCP create/update/read support.
- **Verification:** `mix precommit` passes with 379 tests; Credo strict reports
  no issues.
- **Assumptions:** Blank fit means not rated. Fit labels use green, amber, and
  red treatments respectively and remain text-labeled.
- **Blockers:** None.
- **Next:** Await review of Phase 24.

### 2026-12-01

- **Done:** Phase 23 — set phone-width text inputs, selects, and textareas to
  16px to prevent iOS Safari's focus-triggered zoom while preserving user zoom
  and desktop typography.
- **Verification:** Generated CSS contains the <=639px, 16px rule.
  `mix assets.build` passes; `mix precommit` passes with 376 tests.
- **Assumptions:** Applied the mobile sizing rule app-wide to ensure all
  interactive forms behave consistently.
- **Blockers:** No Safari device available for direct confirmation.
- **Next:** Await review of Phase 23.

### 2026-12-01

- **Done:** Began Phase 23 by setting mobile text inputs, selects, and textareas
  to 16px to prevent iOS Safari's automatic focus zoom. Browser zoom remains
  available; desktop control sizing is unchanged.
- **Verification:** Pending.
- **Assumptions:** Apply the size rule below the existing 640px `sm` breakpoint
  across the app's form controls.
- **Blockers:** No Safari device/browser available for direct confirmation.
- **Next:** Build assets, run tests and `mix precommit`.

### 2026-12-01

- **Done:** Phase 22 — limited application-list tag chips to five with a “+N
  more” hint and added a “Show all tags” disclosure for the tag filter. Added
  scoped usage ranking for the default filter tags, with alphabetical ties.
  Updated context and LiveView coverage. Also added the iOS Home Screen icon at
  `priv/static/images/apple-touch-icon.png` and wired Apple touch icon metadata.
- **Verification:** `mix precommit` passes with 376 tests.
- **Assumptions:** The application row remains the route to the full tag list;
  the details page is the expansion path for application tags. The filter
  disclosure is initially collapsed. Popularity counts all of the user's
  applications, including archived ones; tags with no applications sort last.
- **Blockers:** None.
- **Next:** Review the iPhone listing and confirm whether additional mobile
  changes are wanted.

### 2026-12-01

- **Done:** Phase 21 — added the predefined `Not Pursuing` status at position
  15, with reversible migration, negative status styling, and availability in
  the application status selector and MCP statuses list. Updated product/task
  documentation.
- **Verification:** Migration applied; `mix precommit` passes with 374 tests.
- **Assumptions:** Use this status when the user decides not to apply (including
  relocation constraints); archiving remains a separate action to hide it from
  the default list.
- **Blockers:** None.
- **Next:** Await review of Phase 21.

### 2026-12-01

- **Done:** Began Phase 21 by adding the reversible status migration for
  `Not Pursuing`, assigning it the next position, and mapping it to the negative
  status color family.
- **Verification:** Pending.
- **Assumptions:** This status means the user chose not to apply (including due
  to relocation); archive separately to hide it from the default list.
- **Blockers:** None.
- **Next:** Update status tests/docs, run migration and `mix precommit`.

### 2026-12-01

- **Done:** Phase 20 — made Start Date the default application-list sort,
  descending, while retaining Created Date and Last Updated as alternate sort
  fields. Applications without a start date sort after dated applications.
- **Verification:** `mix precommit` passes with 374 tests.
- **Assumptions:** Kept created-date sorting available as an explicit option;
  Start Date defaults to descending.
- **Blockers:** None.
- **Next:** Await review of Phase 20.

### 2026-12-01

- **Done:** Phase 19 — added an account timezone column, browser auto-detection
  hook, scoped timezone persistence with validation, and server-side local
  formatting for application-list creation timestamps. Updated product/task
  documentation.
- **Verification:** Migration applied; `mix precommit` passes with 372 tests.
- **Assumptions:** Store the detected IANA timezone on the account; keep other
  screens' timestamps unchanged for now. Unset or invalid zones display UTC.
- **Blockers:** None.
- **Next:** Await review of Phase 19.

### 2026-12-01

- **Done:** Emphasized company names in application-list rows with a stronger
  type weight, slightly larger size, and the evergreen primary color so they
  read as a clear secondary hierarchy alongside the position.
- **Verification:** `mix precommit` passes with 364 tests.
- **Assumptions:** Kept the existing row layout and status colors unchanged; the
  distinction is typographic/color only.
- **Blockers:** None.
- **Next:** Await review.

### 2026-12-01

- **Done:** Added optional application benefits/perks notes, including a
  nullable database column, whitespace trimming/blank-to-NULL handling,
  create/edit and details UI, and MCP create/update/read exposure. Updated
  `PRODUCT.md` and `TASKS.md`.
- **Verification:** `mix ecto.migrate` and `mix precommit` pass; 364 tests.
- **Assumptions:** One free-text field covers benefits such as PTO and provided
  equipment; no length limit was added.
- **Blockers:** None.
- **Next:** Await review of Phase 18.

### 2026-11-27

- **Done:** Added Open Graph and Twitter large-card metadata to the shared page
  head, plus a branded 1200×630 PNG share image at
  `priv/static/images/job-tracker-share.png`. The card uses the existing
  evergreen/amber identity and describes the app without exposing private
  content.
- **Verification:** Confirmed the PNG dimensions are 1200×630.
  `mix precommit` passes with 361 tests.
- **Assumptions:** Share metadata is site-wide and identifies the public login
  landing page as “Job Tracker beta”; the production canonical URL uses the
  configured endpoint host.
- **Blockers:** None. WhatsApp preview cache may take time to refresh after
  deployment.
- **Next:** Deploy the change and validate/refresh the preview in WhatsApp's
  sharing cache.

### 2026-11-27

- **Done:** Phase 17 — added the temporary-password flag (default false), a
  same-login-page forced change flow with matching new-password confirmation,
  admin flag controls, and a refreshed admin users form/list.
- **Verification:** `mix precommit` passes with 361 tests.
- **Branch:** `feat/temporary-password-change`.
- **Assumptions:** A temporary user submits their current password once to
  reveal the forced-change prompt, then re-enters it with the new password and
  confirmation. No authenticated session is granted before the change.
- **Blockers:** None.
- **Next:** Await review.

### 2026-11-19

- **Done:** Merged `main` (MCP lane) into this UI v2 branch. Both lanes
  independently used Phase 15/16 numbering, so `TASKS.md` now lists the UI lane
  and the MCP lane as separate sections and `SESSION.md` keeps one log entry per
  lane. No functional changes were made in the merge.
- **Verification:** Resolved documentation conflicts by hand; auto-merged code
  (`layouts.ex`, `mcp_oauth_controller.ex`) reviewed and the full suite run after
  the merge.
- **Commit:** Merge commit on `new-ui-v2`.
- **Blockers:** None.

- **Done:** Phase 16 (UI v2): replaced the cobalt palette with evergreen and
  amber, switched Heroicons to solid by default, and updated the design decisions
  and README screenshot.
- **Verification:** Browser proof covered login and applications on desktop;
  the 375px application list had no page-level horizontal overflow. `mix
  precommit` passes with 354 tests and Credo strict reports no issues.
- **Commit:** `Phase 16: UI v2 Palette and Icon Theme`.
- **Assumptions:** Status colors, product behavior, and the supplied wordmark
  remain unchanged. The local screenshot uses an isolated v2 preview account.
- **Blockers:** None.
- **Next:** Await Phase 16 review; production blockers remain operator-owned.

- **Done:** Phase 16 (MCP lane): began after a local OAuth issuer mismatch. The
  development issuer now derives from `PORT` (default `4000`) and can be
  overridden with `MCP_OAUTH_ISSUER_URL`; resource URL defaults to that issuer's
  `/mcp`. OAuth metadata endpoint construction is slash-safe. Added metadata
  coverage and updated README/deployment configuration docs.
- **Verification:** `PORT=4005 mix run` reports issuer
  `http://localhost:4005/`, resource `http://localhost:4005/mcp`, and listener
  port `4005`. OAuth metadata/auth tests pass (13 tests), and `mix precommit`
  passes with 357 tests.
- **Assumptions:** See Phase 16 in `TASKS.md`.
- **Blockers:** None identified.
- **Next:** Await review of Phase 16.

- **Done:** Phase 15 (MCP lane): changed the navigation label to “MCP” while
  retaining `/mcp-tokens`; added a scoped OAuth connection list and
  confirmation-gated family revocation alongside PAT management. Updated
  `PRODUCT.md`, `TASKS.md`, and added LiveView coverage for listing, revocation,
  and cross-user isolation.
- **Verification:** Targeted MCP token LiveView tests pass (7 tests).
  `mix precommit` passes with 357 tests. `mix deps.get` was needed in the new
  worktree; it reported an existing Plug advisory for the locked version.
- **Assumptions:** An OAuth authorization is represented by a token family, so
  revocation invalidates its access and refresh rows without affecting other
  authorizations for that client.
- **Blockers:** None identified.
- **Next:** Await review of Phase 15.

- **Done:** Re-captured the README screenshot from the current v2 application
  list at 1365×768; the rendered layout matches the latest implementation.
- **Verification:** Preview started on port 4001; application list rendered
  with no page-level horizontal overflow at desktop width.
- **Commit:** `Phase 16: Refresh README Screenshot`.
- **Assumptions:** Screenshot data is isolated local preview data.
- **Blockers:** None.
- **Next:** Await Phase 16 review; production blockers remain operator-owned.

- **Done:** Phase 15 (UI lane): cropped the supplied beta logo into wordmark and
  icon assets, updated the shared shell, login, OAuth consent, and favicon, and
  documented UI decisions and the application-list screenshot.
- **Verification:** Browser proof covered login, dashboard, applications,
  OAuth consent, and a 375px viewport with no page-level horizontal overflow.
  `mix precommit` passes with 354 tests; Credo strict reports no issues.
- **Commit:** `Phase 15: Beta UI Refresh`.
- **Assumptions:** The existing light theme, product flows, and status colors
  remain unchanged. The original `new-logo.png` is kept at the repository root.
  The screenshot uses the local demo seed account.
- **Blockers:** None.
- **Next:** Await Phase 15 review; production blockers remain operator-owned.


- **Done:** Phase 14: added DCR for public MCP clients, OAuth metadata and
  endpoints, Authorization Code + PKCE consent, hashed resource-bound access
  and rotating refresh tokens, revocation, and OAuth support alongside PAT
  authentication. Added initial protocol tests and updated `PRODUCT.md`,
  `TASKS.md`, `README.md`, `docs/SECURITY.md`, and `docs/DEPLOYMENT.md`.
- **Verification:** OAuth and MCP auth tests pass; `mix precommit` passes with
  354 tests and Credo strict reports no issues.
- **Commit:** `3eefd36` — `Phase 14: Add OAuth authentication for MCP`.
- **Assumptions:** ChatGPT-facing OAuth uses one `job-tracker` scope. Access
  tokens last 10 minutes; refresh tokens last 30 days. Public DCR is supported;
  Client ID Metadata Documents and confidential clients are not. OAuth issuer
  and MCP resource URLs are derived from `PHX_HOST`, with `MCP_RESOURCE_URL`
  available when the external MCP URL differs.
- **Existing work preserved:** The menu icon edit in `layouts.ex` and the
  untracked demo seed files predate this OAuth task and are not included in its
  commit.
- **Blockers:** None identified. Production DCR should be rate-limited at the
  reverse proxy.
- **Next:** Await review of Phase 14; production deployment must run the new
  migration and configure `PHX_HOST`/`MCP_RESOURCE_URL`.

### 2026-11-18

- **Done:** Applied dashboard summary metrics on `rev5-opencode-deepseek`: linked, user-scoped counts for applications, tags, resumes, and in-progress applications. In-progress excludes archived applications.
- **Verification:** Source branch checks passed before transfer (`mix precommit`, 78 tests); destination verification pending.
- **Assumptions:** Accepted is included in in-progress; the destination branch's Ghosted status is excluded. The destination's existing admin, archiving, and resume functionality remains preserved.
- **Blockers:** None.
- **Next:** Run `mix precommit` on the destination branch.

- **Done:** Phase 13 — Admin role and user management. Added `is_admin` to
  users, `Scope.admin?/1`, and admin-gated `Accounts` functions for listing,
  creating, and deleting users and managing MCP tokens across users. Added
  `--admin` to `mix users.create`. Added `AdminLive.Index` and
  `AdminLive.Tokens` with routes and an admin-only nav link, plus 2 LiveView
  tests. Updated `PRODUCT.md`, `TASKS.md`, and `SESSION.md`. `mix precommit`
  passes with 349 tests.
- **Commits:** (pending) `Phase 13: Add admin role and user management`.
- **Assumptions:** Administrators are provisioned via `mix users.create --admin`
  or promoted in the UI; no self-deletion or self-demotion is allowed.
- **Blockers:** None.
- **Next:** Await review of Phase 13.

### 2026-11-18

- **Done:** Phase 12 — Application start date, ghosted status, and archiving.
  Added `start_date` (date) and `archived_at` (utc_datetime) columns, seeded
  the `ghosted` status (position 14), and added archive/unarchive context
  functions. Archived applications are hidden by default with an active/archived/
  all filter on the list; archive/unarchive buttons on the details page; start
  date on the form/details. Included `start_date` and `archived_at` in the MCP
  serializer and added `applications_archive`/`applications_unarchive` tools.
  Updated `PRODUCT.md`, `TASKS.md`, and `SESSION.md`. `mix precommit` passes
  with 347 tests.
- **Commits:** (pending) `Phase 12: Add start date, ghosted status, and archiving`.
- **Assumptions:** Budgets and start dates are optional. Archiving is
  reversible and touches `updated_at`; it does not change status.
- **Blockers:** None.
- **Next:** Await review of Phase 12.

### 2026-11-18

- **Done:** Phase 11 — Application budget range. Added `budget_min` and
  `budget_max` integer columns to `job_applications`, with non-negative and
  min<=max validation and blank-to-null normalization in `JobApplication`.
  Surfaced the range in `ApplicationForm` and the application details page.
  Added both fields to the MCP serializer and to `applications_create`/
  `applications_update`. Updated `PRODUCT.md`, `TASKS.md`, and `SESSION.md`.
  `mix precommit` passes with 347 tests.
- **Commits:** (pending) `Phase 11: Add application budget range`.
- **Assumptions:** Budgets are whole units (no currency or cents). Blank
  inputs are stored as `NULL`.
- **Blockers:** None.
- **Next:** Await review of Phase 11.

### 2026-11-18

- **Done:** Phase 10 — MCP token management UI. Added
  `TrackMyJobExWeb.McpTokenLive.Index` with a create form (name, optional
  expiry in days) that reveals the plaintext once, a list of the signed-in
  user's tokens with name, prefix, created/last-used/expires timestamps, and a
  confirmation-gated revoke. Added the `/mcp-tokens` route under the
  authenticated `live_session` and a nav link. Added 4 LiveView tests. Updated
  `PRODUCT.md`, `TASKS.md`, and `SESSION.md`. `mix precommit` passes with 346
  tests.
- **Commits:** (pending) `Phase 10: Add MCP token management UI`.
- **Assumptions:** Plain list assign instead of a stream, for reliable updates
  after revoke.
- **Blockers:** None.
- **Next:** Await review of Phase 10.

### 2026-11-18

- **Done:** Phase 9 — MCP server. Added `phantom_mcp ~> 0.8.0`, a `:mcp`
  pipeline, and a `/mcp` Streamable HTTP route. Added the `mcp_tokens` table
  and `TrackMyJobEx.Accounts.MCPToken`, with scoped create/list/get/revoke and
  global verification, plus `mix mcp.tokens.create|list|revoke`. Implemented
  `TrackMyJobExWeb.MCP.Router` with `connect/2` Bearer-token authentication and
  14 tools (applications CRUD + status/history, resumes CRUD, tags_list,
  statuses_list), a serializer, and thin tool handlers over the existing
  contexts. Added 14 context tests, 9 auth tests, 13 tool tests, and 11 Mix
  task tests (342 total). Updated `PRODUCT.md`, `TASKS.md`, `README.md`, and
  `docs/SECURITY.md`. `mix precommit` passes.
- **Commits:** (pending) `Phase 9.8: Expose applications and resumes over MCP`.
- **Assumptions:** Personal access tokens over Streamable HTTP instead of OAuth
  2.1, as confirmed during planning. `last_used_at` is throttled to one write
  per five minutes. `Phantom.Tracker` is added to the supervision tree.
- **Blockers:** None.
- **Next:** Await review of Phase 9.

### 2026-11-18

- **Done:** Phase 8, task groups 8.1–8.9. Added many independent resumes per
  user with a title, body, required email (prefilled from the signed-in user),
  optional full name, headline, phone, and location, and optional LinkedIn,
  GitHub, and portfolio URLs. Added the `resumes` and `resume_tags` tables with
  cascades and indexes, the `Resume`/`ResumeTag` schemas, and the scoped
  `TrackMyJobEx.Resumes` context with transactional create/update-with-tags and
  ownership checks. Added `ResumeLive.Index/New/Edit/Show`, the shared
  `ResumeForm`, nav and dashboard links, and updated the tag deletion copy.
  Added `mix resumes.create EMAIL [--title TITLE]` for creating a simple
  starting resume for an existing user. Updated `docs/SECURITY.md` with the
  resume and `ResumeTag` isolation matrices. Phase 8 added 47 tests (295 total);
  `mix precommit` passes.
- **Commits:** `Phase 8.9: Add a resume creation Mix task` (this commit; see
  `git log`), following `Phase 8.8: Add resume versions with tags`.
- **Assumptions:** See the Assumptions Made section above.
- **Blockers:** None. Operator-only infrastructure items are unchanged.
- **Next:** Await review of Phase 8; the operator checklist remains the only
  path to release.

### 2026-11-18

- **Done:** Presentation-only UI refresh across the whole app. Added design
  tokens in `assets/css/app.css` (ink `#101720`, ink-muted `#5A6675`, canvas
  `#F1F4F7`, surface `#FFFFFF`, rule `#CBD3DC`, cobalt `#1F4FD8`; system sans for
  UI and system mono for timestamps/counts), a single light daisyUI theme, five
  status colour families, a vertical history timeline, a modal entrance
  animation, and a `prefers-reduced-motion` block. Added
  `TrackMyJobExWeb.UI` (`status_badge/1`, `status_marker/1`, `tag_chip/1`,
  `empty_state/1`, `confirm_modal/1` with a colocated `.Modal` hook for focus,
  Tab trapping, Escape, and focus restore). Reworked the app shell (sticky
  header, wrapping nav, `active` section highlight, mono email), restyled the
  shared input/header/flash primitives, and rewrote the list, details, create,
  edit, tags, login, and dashboard screens. Deleted the native `data-confirm`
  flows in favour of real modals and changed tag pickers to checkbox chips.
  Updated the LiveView and end-to-end tests for the two-step delete flow and
  chip state. `mix precommit` passes with 248 tests. Validated every screen at a
  390px-wide viewport: no horizontal overflow, the modal becomes a bottom sheet,
  and the status history timeline is vertical. (A daisyUI `.timeline` class
  collision initially forced the history items horizontal; the styles were
  renamed to `.history-*`.)
- **Screens:** login (centered panel, no nav when signed out); dashboard (copy +
  links to Applications and Tags); application list (dense ledger rows with a
  3px status edge, always-visible filter bar with a 2-column mobile grid,
  removable filter chips, direction toggle, both empty states, pagination,
  confirmation modal); application details (status badge in the header, status
  change panel with "current status since", two-column body, full-width
  oldest-first timeline, confirmation modal); create/edit (sectioned form with
  datalists, checkbox tag chips, comma-separated new tags, sticky action row);
  tags (ledger rows, inline rename, confirmation modal); login.
- **Deliberately not done:** no dark mode or theme switch, no new dashboard
  stats/queries, no new product features, no changes to contexts, schemas,
  migrations, URL contracts, ownership logic, or flash strings. The temporary
  demo seed files (`lib/mix/tasks/demo.seed.ex`,
  `test/mix/tasks/demo_seed_test.exs`) remain untracked from the earlier session.
- **Mobile check:** at 390px the header wraps the nav onto a second line, the
  list/filter/tag rows stack without clipping, the timeline is vertical, and
  the delete modal is a full-width bottom sheet. Text contrast is at least
  5.3:1 for muted text and 6.3:1 or better for status text.
- **Assumptions:** See the Assumptions Made section above.
- **Blockers:** None for the UI refresh. Operator-only infrastructure items are
  unchanged.
- **Next:** Await review of the UI refresh; the operator checklist in
  `docs/DEPLOYMENT.md` remains the only path to release.

### 2026-11-16

- **Done:** Phase 7, task groups 7.1–7.7. Hardened production cookies
  (`HttpOnly`, `Secure`, `SameSite=Lax`), enabled `force_ssl` with one-year HSTS
  and `/health` exclusion, added safe-URL regression tests, and ignored database
  sidecars, `.env*`, backups, and release artifacts. Reviewed tenant isolation
  end to end, added cross-user tag-association and filter-option tests, and
  documented the resource × operation matrix. Added SQLite production settings
  (WAL, foreign keys, 5-second busy timeout, pool 5, tuned queues), a composite/
  NOCASE index migration, and changed company/recruiter filters to
  `COLLATE NOCASE`; confirmed index-backed plans with `EXPLAIN QUERY PLAN`. Added
  `DATABASE_PATH`/`DATA_DIR` handling, a database-backed `/health` endpoint, and
  verified a production release boot. Added online `sqlite3 .backup` backup and
  restore scripts and verified a restore with matching counts/schema and
  `integrity_check: ok`. Added release scaffolding, a hardened non-root Docker
  image using `tini`, GitHub Actions CI, and a full end-to-end test. Wrote
  `docs/DEPLOYMENT.md` and `docs/SECURITY.md`. The suite is 241 tests (up from
  231) and `mix precommit` passes.
- **Commits:**
  - `2a0861a` Phase 7.1: Harden production cookies, transport security, and URL rendering
  - `a6c4413` Phase 7.2: Add tenant isolation coverage and production query indexes
  - `0dc6205` Phase 7.3: Add health endpoint and production runtime configuration
  - `11c2c44` Phase 7.4: Add SQLite backup and restore tooling
  - `6d66063` Phase 7.5: Add release, Docker, and CI deployment pipeline
  - `077ccfd` Phase 7.6: Add end-to-end workflow test
  - Phase 7.7: Document Phase 7 and update handoff (this commit; see `git log`)
- **Assumptions:** See the Assumptions Made section above.
- **Blockers:** Operator-only: DNS/TLS, persistent volume, production secrets,
  external monitoring/logging, scheduled encrypted off-site backups, and the
  actual deploy step.
- **Next:** Await Phase 7 review; complete the operator checklist and deploy.

### 2026-11-16

- **Done:** Phase 6, task groups 6.1–6.11. Added
  `JobApplications.list_applications_filtered/2` plus `normalize_filters/2`,
  `filter_options/1`, and `page_size/0` for case-insensitive partial search,
  status/company/recruiter/tag filters with AND semantics, whitelisted sorting
  by creation or update date in both directions, and 25-per-page pagination.
  Rewrote `ApplicationLive.Index` to keep search, filter, sort, and page state
  in the URL query string using `handle_params/3` and `push_patch`, with
  dropdowns from the user's own values, separate no-applications and no-matches
  empty states, and responsive Tailwind layout. Added 28 tests (231 total),
  including wildcard escaping, tag AND semantics, sorting, pagination, invalid
  parameters, URL restoration, and cross-user isolation; `mix precommit` passes.
- **Commits:**
  - `f0d4eea` Phase 6.1: Implement search, filters, and sorting queries
  - Phase 6.11: Add listing UI, LiveView tests, and document phase (final Phase 6
    commit; see `git log`)
- **Assumptions:** See the Assumptions Made section above.
- **Blockers:** None.
- **Next:** Await Phase 6 review, then start Phase 7.1 security review.

### 2026-11-16

- **Done:** Phase 5, task groups 5.1–5.9. Verified the Phase 3 status wiring
  and default `Interested` status (5.1–5.2, no code changes). Application
  creation now writes the application and its initial history row atomically.
  Added `StatusChange` form validation and scoped
  `change_status_changeset/3`/`change_status/4` context functions using
  `Ecto.Multi` for status + history updates, same-status and unknown-status
  rejection, trimmed optional notes with a 2,000-character limit, and
  append-only history reads. The details page now has a status-change form and
  a chronological timeline with previous status, new status, timestamp, and
  notes. Added 14 tests (203 total), including transactional rollback and
  cross-user isolation; `mix precommit` passes.
- **Commits:**
  - `628577c` Phase 5.3: Create initial history and status change context
  - `999b6b9` Phase 5.8: Display application timeline and status change form
  - Phase 5.9: Add status history tests and document phase (final Phase 5
    commit; see `git log`)
- **Assumptions:** See the Assumptions Made section above.
- **Blockers:** None.
- **Next:** Await Phase 5 review, then Phase 6.1 search.

### 2026-11-16

- **Done:** Phase 4, task groups 4.1–4.10. Added protected LiveViews for
  application list/create/edit/details/delete and tag list/rename/delete;
  enabled Applications/Tags navigation; added company/recruiter suggestions,
  existing-tag multi-select, comma-separated inline tag creation, safe job URL
  rendering, read-only history display, and confirmation-gated hard deletes.
  Added scoped context functions for suggestions, create/update with tags, tag
  sync, and tag get/reuse/change. Tag/application writes are transactional and
  validate ownership. Added 67 tests (189 total). `mix precommit` passes.
- **Commits:**
  - `cd44643` Phase 4.1: Implement application listing
  - `8871e4e` Phase 4.2: Implement application creation
  - `ddad5de` Phase 4.3: Implement application editing
  - `3719a00` Phase 4.4: Implement application details
  - `5a9d631` Phase 4.5: Implement application deletion
  - `99a264e` Phase 4.6: Implement company and recruiter fields
  - `d4e7a33` Phase 4.7: Suggest company and recruiter values
  - `5c97eba` Phase 4.8: Implement inline tag creation
  - `888a781` Phase 4.9: Implement standalone tag management
  - Phase 4.10: Implement application-tag associations (final Phase 4 commit;
    see `git log`)
- **Assumptions:** See the Assumptions Made section above.
- **Blockers:** None. Phase 5.1/5.2 overlap already-completed Phase 3 work; Phase
  5 should verify and mark them instead of reimplementing.
- **Next:** Await Phase 4 review, then Phase 5.1–5.9.

### 2026-11-14

- **Done:** Phase 3, task groups 3.1–3.10. Added the JobApplication,
  ApplicationStatusHistory, Status, Tag, and ApplicationTag schemas; created and
  seeded the 13 global statuses in a migration; added foreign keys, not-null
  constraints, join uniqueness, the case-insensitive per-user tag index, and the
  `(user_id, company_name)` index; implemented the scoped
  `TrackMyJobEx.JobApplications` and `TrackMyJobEx.Tags` contexts with
  association helpers that touch `updated_at`; added fixtures and 39 domain
  tests covering validation, trimming, URL rules, defaults, ordering, cascades,
  case-insensitive tag uniqueness, and cross-user isolation. All checks pass via
  `mix precommit`; full suite is 122 tests.
- **Commits:**
  - `81f9420` Phase 3.1: Implement JobApplication schema
  - `99ea923` Phase 3.2: Implement ApplicationStatusHistory schema
  - `c5d90de` Phase 3.3: Implement Status schema and seed statuses
  - `0615da5` Phase 3.4: Implement Tag schema
  - `c83d3a1` Phase 3.5: Implement ApplicationTag association
  - `388074b` Phase 3.6: Add database constraints and indexes
  - `4c5de07` Phase 3.7: Add case-insensitive tag uniqueness index
  - `e4ed9a6` Phase 3.8: Add user company name index
  - `4cb92e3` Phase 3.9: Implement Phoenix contexts
  - Phase 3.10: Add domain tests (final Phase 3 commit; see `git log`)
- **Assumptions:** See the Assumptions Made section above.
- **Blockers:** None.
- **Next:** Phase 4.1 — implement application listing.

### 2026-11-14

- **Done:** Phase 2, task groups 2.1–2.9. Generated password authentication with
  bcrypt; disabled registration and removed reset/confirmation/magic-link/
  settings/mailer flows and the Swoosh dependency; added regression tests for
  removed routes; implemented password login/logout and navigation; added
  `mix users.create` with tests for success, duplicate/case-insensitive email,
  invalid email, short password, and bad arguments; protected the dashboard and
  logout route with both plug and LiveView `on_mount` hooks; documented tenant
  isolation conventions; added scope, session-isolation, protected-route, and
  helper tests. All checks pass via `mix precommit`.
- **Commits:**
  - `19122e4` Phase 2.1: Implement authentication
  - `ffc2d65` Phase 2.2: Disable public registration
  - `30c5b6a` Phase 2.3: Remove password reset and confirmation flows
  - `1bc563e` Phase 2.4: Add no-public-registration test
  - `72e2986` Phase 2.5: Implement login and logout
  - `518996a` Phase 2.6: Implement mix users.create
  - `69cb10c` Phase 2.7: Add authenticated route protection
  - `2f48670` Phase 2.8: Define tenant isolation conventions
  - `fa0aa7a` Phase 2.9: Add ownership authorization tests
  - `4a5b83a` Phase 2.3: Remove remaining mailer configuration (follow-up)
- **Assumptions:** See the Assumptions Made section above.
- **Blockers:** None.
- **Next:** Implement the `JobApplication` schema (Phase 3).

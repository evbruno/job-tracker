# Job Tracker — Implementation Tasks

## Current Project Status

**Current phase:** Phase 30 — User Config and Resume Field Sync

**Overall status:** Phases 1–30 complete on this worktree.

**Current milestone:** Phase 30 — User Config and Resume Field Sync.
**Current task group:** Phase 30 — User Config and Resume Field Sync.

---

## Phase 30 — User Config and Resume Field Sync

- [x] Add the shared email field to User Config and validate it.
- [x] Prefill new resumes with every shared User Config field, including email.
- [x] Add **Save** and **Save and Update All Resumes** actions to User Config.
- [x] Apply the shared profile values to every owned resume in one transaction.
- [x] Replace resume-list row navigation with view and print icon actions.
- [x] Add context, LiveView, and cross-user isolation coverage.
- [x] Confirm bulk overwrites before saving; Cancel leaves both config and resumes unchanged.
- [x] Explain User Config precedence and account fallback in the new-resume email hint.
- [x] Update product and session documentation.
- [x] Run `mix precommit`.

**Acceptance criteria:**

- User Config and the resume form expose the same shared profile fields: email,
  full name, headline, phone, location, LinkedIn, GitHub, and portfolio.
- New resumes prefill the shared values from User Config and remain editable.
- **Save** saves the defaults without touching existing resumes.
- **Save and Update All Resumes** saves and applies the shared values to every
  resume owned by the user only after explicit confirmation; Cancel saves nothing.
  Blank values clear optional resume fields and a blank email falls back to the
  account email.
- Another user's resumes are never updated.
- The resume list offers separate view and print icon actions instead of making
  the whole row navigate.
- `mix precommit` passes.

**Completion notes:** User Config now stores and validates an optional default
email and shares the same profile fields as resumes. New resumes prefill those
values, preferring the User Config email over the account email. The User Config
page has **Save** (defaults only) and **Save and Update All Resumes** (defaults
plus every owned resume in one transaction, after a confirmation that describes
overwrites and blank clearing). Cancel leaves both unchanged. The new-resume
email hint explains User Config precedence and account fallback. Resume rows no longer navigate as a
whole; each row has accessible view and print icon actions, with print linking
directly to `/resumes/:id/print`.

---

## Phase 29 — Standalone CV Printing

- [x] Add an authenticated standalone resume print page accessible from resume details.
- [x] Render only that resume, with its sanitized Markdown, contact details, and links.
- [x] Apply the user's saved custom print CSS and browser Print / Save as PDF action.
- [x] Add route authorization, ownership-isolation, and rendering coverage.
- [x] Update product and session documentation.
- [x] Run `mix precommit`.

**Acceptance criteria:**

- A user can print any owned resume without linking it to an application.
- The standalone view contains no application heading or cover letter.
- The view uses the same owner-scoped CSS configuration and browser print flow.
- Anonymous users are redirected to login; another user's resume behaves as not found.
- `mix precommit` passes.

**Completion notes:** Added an authenticated `/resumes/:id/print` view and a
**Print CV** action on resume details. It renders only the selected owner's
resume, applies their saved safe print CSS, and invokes browser Print / Save as
PDF. The focused standalone-print tests and `mix precommit` pass (432 tests).

---
## Phase 27 — PostgreSQL Migration

- [x] Switch app/dev/test/release Repo configuration to PostgreSQL.
- [x] Preserve versioned migrations and make them PostgreSQL-compatible.
- [x] Add a safe, transactional Mix task to import all data from SQLite.
- [x] Make the normal seed flow create usable demo data.
- [x] Configure the public host `jobs.bruno.api.br`.
- [x] Update CI, setup, deployment, and database documentation.
- [x] Test PostgreSQL migrations, the full suite, seed flow, and SQLite import.
- [x] Run `mix precommit`.

**Acceptance criteria:**
- Fresh PostgreSQL databases can be migrated using the current Ecto history.
- Case-insensitive account/tag/company/recruiter behavior works on PostgreSQL.
- SQLite data imports without altering the source, preserving ids and relations;
  import refuses to overwrite existing destination data and rolls back failures.
- `mix ecto.setup` creates demo data and the application works on PostgreSQL.
- Production configuration uses `DATABASE_URL` and
  `PHX_HOST=jobs.bruno.api.br`.
- `mix precommit` passes.

**Completion notes:** The application Repo and all default environments use
PostgreSQL; local dev/test defaults use the supplied `postgres` credentials, and
production requires `DATABASE_URL`. The existing migration history was retained
and translated for PostgreSQL, including expression indexes for case-insensitive
uniqueness/filtering, PostgreSQL bytea and array-compatible columns, and portable
sort ordering. `mix postgres.import_sqlite PATH` reads SQLite through a separate
source Repo, imports all records atomically into an empty migrated PostgreSQL
target, preserves ids/timestamps/relations, advances serial sequences, and never
writes the source. `mix ecto.setup` now seeds an idempotent demo user and five
applications. Configured the temporary host in deploy/runtime settings and
enabled PostgreSQL service-backed CI. The full suite and importer integration
test pass; `mix precommit` passes with 402 tests.
The Postgrex dependency is constrained to the compatible `~> 0.23.0` series.
The Docker image service label matches the separate Kamal service
`job-tracker2`.
Makefile targets `db-backup` and `db-restore` support a verified custom-format
dump and a non-overwriting staging restore. The production host is
`jobs.bruno.api.br`.

The restore target is replaced on each run after the custom-format dump is
validated; the `jobtracker` restore role is created if absent and enabled to log in.

`make start-staging-server` starts the local Phoenix server in IEx with
`DATABASE_URL` set to `jobtracker-staging`.

---

## Phase 28 — CV Markdown, Application Materials, and User Config

The plan was approved and implementation is underway. This phase supersedes the
earlier product decision that resume/application linking and PDF output were out
of scope.

### 28.1 Markdown rendering

- [x] Select and add a Markdown parser; justify the dependency.
- [x] Render resume bodies, application cover letters, and status-change notes
  as Markdown.
- [x] Sanitize generated HTML; do not trust raw user HTML.
- [x] Keep existing plain-text resume bodies readable without conversion.
- [x] Update MCP tool schemas and field descriptions for resume bodies,
  application cover letters, and status-change notes: mark Markdown strings
  with `contentMediaType: "text/markdown"` where supported; explicitly describe
  them as Markdown source, not HTML. Treat descriptions as the reliable signal
  because clients may ignore schema annotations. MCP responses return stored
  Markdown source, not rendered HTML.

**Progress:** MDEx 0.15 is used for CommonMark rendering and its built-in
Ammonia-backed sanitizer. It was selected instead of Earmark because the
available Earmark release reported a stored-XSS security advisory. Resume bodies,
status-change notes, and application cover letters render as sanitized Markdown;
existing plain-text resume bodies remain legible. MCP descriptions identify all
three fields as Markdown source, and responses continue returning stored source.
The current Phantom MCP field DSL does not expose `contentMediaType`, so
descriptions are the available compatibility signal.

### 28.2 Application materials

- [x] Add an optional Markdown cover-letter field to applications.
- [x] Allow each application to link to at most one current-user resume; permit
  one resume to be reused by multiple applications.
- [x] Validate resume ownership in scoped context functions; reject cross-user
  or unknown resume IDs.
- [x] Add resume selection to application create/edit, and show a resume link on
  application details and in the application list.
- [x] When a resume is deleted, remove its application link without deleting the
  application or cover letter.

### 28.3 User Config

- [x] Add a scoped user profile configuration page and persistence for optional
  full name, headline, phone, location, LinkedIn URL, GitHub URL, and portfolio
  URL defaults.
- [x] Validate profile URLs as absolute HTTP(S) URLs with a host.
- [x] Prefill new resumes from profile defaults; do not alter existing resumes
  when profile defaults change.
- [x] Let the user save or reset custom CV print CSS. Restrict its size and
  prevent external resource loading; blank or invalid CSS must leave the default
  print design usable.

### 28.4 Application print view

- [x] Add an authenticated print-friendly application materials page containing
  the linked resume and optional cover letter.
- [x] Add print CSS for page margins, typography, page breaks, and hiding app
  navigation/actions.
- [x] Provide a Print / Save as PDF action using the browser; do not add a
  server-side PDF renderer or persist generated PDFs.
- [x] Keep output legible in grayscale and test custom CSS application.

### 28.5 Tests and documentation

- [x] Add migration/context, Markdown safety (including status notes),
  form, list/detail, print-view, profile-default, and cross-user isolation
  coverage.
- [x] Update `PRODUCT.md`, `TASKS.md`, and `SESSION.md` as implementation
  progresses.
- [x] Run `mix precommit`.

**Acceptance criteria:**

- Resume bodies, cover letters, and status-change notes render supported
  Markdown safely; existing plain-text resume content remains usable.
- Applications can link to one of the owner's resumes, and that link is visible
  in the application list and details page. Other users' resumes cannot be
  linked or revealed.
- Application-specific cover letters can be created, edited, viewed, printed,
  and identified as Markdown source in MCP schemas/descriptions.
- MCP consumers can identify resume bodies, cover letters, and status-change
  notes as Markdown source from field descriptions even when they ignore
  `contentMediaType` annotations; MCP returns source, not rendered HTML.
- The print view presents the linked CV and optional cover letter and works
  with browser Print / Save as PDF without server-side PDF generation.
- User Config values are isolated, validated, prefill new resumes only, and
  custom CSS cannot load external resources.
- `mix precommit` passes.

**Planned decisions:** One resume per application; a resume may be reused.
Deleting a resume unlinks it while preserving the application and cover letter.
Profile values prefill only new resumes. Application materials use browser
print-to-PDF. MCP changes are limited to documenting Markdown input/output for
the affected fields; no unrelated MCP tool additions or behavior changes.

**Presentation decision:** The print view contains only the documents for now;
there is no application/company heading.

**Completion notes:** Application cover letters are optional Markdown; each
application can link to one owner-validated resume, and resumes can be reused.
Resume deletion nullifies the link while preserving the application and cover
letter. User Config is owner-scoped, validates profile URLs, and prefills only
new resumes. Custom print CSS is limited to 10,000 bytes and rejects external
resource loading. The authenticated print view contains only the resume and
optional cover letter and invokes the browser's Print / Save as PDF flow.
MCP field descriptions identify Markdown source and clarify that content is not
rendered HTML. The Phase 28 migrations run on PostgreSQL, and `mix precommit`
passes with 429 tests. The PostgreSQL port was merged into `main` by fast-forward
at `f14003b`.

---

## Phase 26 — Test Coverage Reporting and Improvements

- [x] Add `mix coverage` with ExCoveralls per-file and HTML reports.
- [x] Upload CI coverage to Coveralls and add a README percentage badge.
- [x] Add tests for application details actions, admin account/token flows,
  account authorization cases, and MCP origin allow-list behavior.
- [x] Keep coverage informational without an unreviewed percentage gate.
- [x] Run `mix precommit`.

**Completion notes:** Coverage increased from 81.10% to 86.2% with 400 passing
tests. Targeted modules now report `ApplicationLive.Show` 91.3%, `Accounts`
94.1%, and `MCP.Origin` 100%. Admin user and token LiveViews are at 81.6% and
87.8%; their remaining uncovered paths include defensive branches not reachable
through normal authorized UI flows. CI uploads results to Coveralls, which
provides the README badge after the repository is enabled there.

---

## Phase 25 — Position Type and MCP Application URLs

- [x] Add an optional `position_type` field with `direct`, `agency`, `contract`,
  and `freelance` values; blank means unspecified.
- [x] Add position type to application create/edit, list and details pages.
- [x] Add a URL-backed position-type filter that combines with existing filters.
- [x] Expose position type through MCP application create/update/list/get.
- [x] Include an absolute HTTPS `application_url` in every serialized MCP
  application, generated from the configured public endpoint URL.
- [x] Add migration, context, LiveView, and MCP coverage; update product/session
  documentation.
- [x] Run `mix precommit`.

**Acceptance criteria:**
- Position type is optional and accepts only the four predefined values.
- Position type is visible when set and filterable through a bookmarkable URL.
- MCP can create, update, filter by, and read position type.
- MCP application responses include the absolute public application URL;
  callers cannot supply or override its host.
- `mix precommit` passes.

**Completion notes:** Added nullable `position_type` storage with inclusion
validation and a per-user filter index. The create/edit form, application list,
details page, bookmarkable web filter, and MCP create/update/list/get tools
support `direct`, `agency`, `contract`, and `freelance`. MCP application
serialization includes `application_url`, built from
`TrackMyJobExWeb.Endpoint.url()` and the application id, so it uses the
configured `PHX_HOST` in production and does not trust a request/client-supplied
host. `mix precommit` passes with 383 tests.

---

## Phase 24 — Position Fit

- [x] Store optional fit as `good`, `moderate`, or `poor`; blank means not rated.
- [x] Add fit selection to application create/edit and a visible label beside
  position titles on the list and details pages.
- [x] Add a URL-backed fit filter that combines with existing filters.
- [x] Expose fit through MCP application create/update/read.
- [x] Add context, LiveView, and MCP coverage; update product/session docs.
- [x] Run `mix precommit`.

**Acceptance criteria:**
- Fit is optional and accepts only the three predefined values.
- Fit is distinct from application status and is visible when set.
- The fit filter is bookmarkable and combines with other filters.
- MCP can create, update, and read fit.
- `mix precommit` passes.

**Completion notes:** Added a nullable `fit` value with `good`, `moderate`, and
`poor` validation. The application form edits it, colored text labels appear
beside rated position titles in the list and details view, and a `fit` URL
parameter filters the list and participates in active-filter chips. MCP
application create/update/read supports the value. `mix precommit` passes with
379 tests.

---

## Phase 23 — Prevent Mobile Safari Form Zoom

- [x] Set mobile form controls to at least 16px text.
- [x] Preserve desktop control typography and user zoom accessibility.
- [x] Verify formatting, assets, and tests.

**Acceptance criteria:**
- On phone-sized viewports, focusing text controls does not trigger Safari's
  automatic page zoom due to undersized control text.
- Browser zoom remains enabled.
- `mix precommit` passes.

**Completion notes:** Added an unlayered mobile-only CSS rule that sets
non-checkbox/radio/hidden form inputs, selects, and textareas to 16px below
640px. Desktop styles are unchanged and no viewport zoom restriction was added.
`mix assets.build` confirms the CSS rule is emitted; `mix precommit` passes
with 376 tests. Direct Safari device verification was unavailable.

---

## Phase 22 — Mobile-friendly Application Listing

- [x] Limit application-row tag chips to five and show a remaining-count hint.
- [x] Show the five most-used tag-filter options initially with a disclosure for
  the rest.
- [x] Order equally used tags alphabetically and count only the current user's
  applications.
- [x] Add LiveView coverage and document the mobile behavior.
- [x] Run `mix precommit`.

**Acceptance criteria:**
- Long tag lists no longer dominate application rows on mobile.
- All application tags remain available on the details page, and every tag
  remains available in the filter.
- The five default filter tags are the most used across the user's applications;
  ties are alphabetical.
- `mix precommit` passes.

**Completion notes:** Application rows render up to five sorted tag chips and a
“+N more” hint; the row still navigates to details, where the complete tag list
is available. The tag filter initially shows five options and includes a native
“Show all tags” disclosure for the rest. Default filter options are ordered by
application usage (archived applications included), then alphabetically.
`mix precommit` passes.

---

## Phase 21 — Not Pursuing Application Status

- [x] Add the predefined `Not Pursuing` status and its migration.
- [x] Include it in the status docs, display mapping, and status tests.
- [x] Run `mix precommit`.

**Acceptance criteria:**
- `Not Pursuing` is available as a selectable application status and through the
  statuses API.
- It has a stable slug and ordered position; the migration can be rolled back.
- `mix precommit` passes.

**Completion notes:** Added `not_pursuing` at position 15 with a reversible
migration, negative status styling, and coverage for the application status
selector and MCP statuses list. `mix precommit` passes with 374 tests.

---

## Phase 20 — Default Application Sort by Start Date

- [x] Make start date the default application-list sort field, descending.
- [x] Keep created date and last updated as alternate sort fields.
- [x] Add context and LiveView coverage; update product/session documentation.
- [x] Run `mix precommit`.

**Acceptance criteria:**
- The list defaults to latest start date first.
- Applications without a start date follow dated applications in descending
  order.
- Existing alternate sort fields continue to work.
- `mix precommit` passes.

**Completion notes:** Start date is the default sort and remains first in the
sort selector; created date and last updated remain available. Both sort
directions are supported. The descending default puts applications without a
start date after dated applications. `mix precommit` passes with 374 tests.

---

## Phase 19 — Timezone-aware Application Timestamps

- [x] Persist the browser-detected IANA time zone on the signed-in user's account.
- [x] Validate time zones server-side and safely fall back to UTC.
- [x] Render application-list timestamps in the user's local time zone on the
  backend.
- [x] Add tests for conversion, invalid zones, and user isolation; update docs.
- [x] Run `mix precommit`.

**Acceptance criteria:**
- Browser time-zone detection never accepts an invalid timezone into storage.
- Application-list timestamps display local date/time and timezone abbreviation.
- Stored timestamps remain UTC, and users without a detected timezone see UTC.
- `mix precommit` passes.

**Completion notes:** Added the nullable `users.time_zone` field and a
browser-detection hook. A scoped account function validates the IANA zone before
storing it. Application-list timestamps are shifted from UTC on the server and
include the local abbreviation; unset/invalid values fall back to UTC. Added
`tzdata` for IANA timezone rules. `mix precommit` passes with 372 tests.

---

## Phase 18 — Application Benefits and Perks

- [x] Add an optional plain-text benefits/perks field to applications.
- [x] Surface it on application create/edit and details pages.
- [x] Include it in MCP application create, update, and read tools.
- [x] Add validation/normalization and UI coverage; document the feature.
- [x] Run `mix precommit`.

**Acceptance criteria:**
- Benefits and perks are optional text, trimmed on save, and blank values are
  stored as `NULL`.
- Users can create, edit, view, and retrieve the field through MCP.
- `mix precommit` passes.

**Completion notes:** Added nullable `benefits` text storage, trimming and
blank-to-NULL normalization, a create/edit textarea, details display, and MCP
create/update/serialization support. `mix precommit` passes with 364 tests.

---

## Phase 1 — Project Foundation

### 1.1 Project Initialization

- [x] Verify Elixir and Erlang/OTP versions.
- [x] Verify Phoenix installation and version.
- [x] Pin Elixir/Erlang versions (`.tool-versions` or equivalent).
- [x] Generate Phoenix application with LiveView and SQLite3 (`--database sqlite3`).
- [x] Initialize Git repository.
- [x] Create initial README.md.

### 1.2 Database

- [x] Configure SQLite3 database files and confirm they are gitignored.
- [x] Configure development database.
- [x] Configure test database.
- [x] Verify Ecto connectivity.
- [x] Verify migrations execute successfully.
- [x] Verify foreign key enforcement and WAL mode are enabled.
- [x] Add a throwaway test confirming that `COLLATE NOCASE` partial unique indexes and `LIKE` search behave as expected, then remove it.

### 1.3 Frontend and Layout

- [x] Verify LiveView setup.
- [x] Configure Tailwind CSS.
- [x] Establish application layout.
- [x] Create basic navigation.
- [x] Create initial dashboard placeholder.

### 1.4 Development Standards

- [x] Establish project coding conventions.
- [x] Create AGENTS.md (point to PRODUCT.md, TASKS.md, SESSION.md and the development rules).
- [x] Configure formatting.
- [x] Configure Credo.
- [x] Configure automated tests.
- [x] Document local development setup.

### 1.5 Verification

- [x] Application starts locally.
- [x] Database connection works.
- [x] Home page renders.
- [x] LiveView interactions work.
- [x] Tests execute successfully.
- [x] Formatting checks pass.
- [x] Initial Git commit created.

---

## Phase 2 — Authentication and User Isolation

- [x] Implement authentication.
- [x] Disable public registration.
- [x] Remove password reset and email confirmation flows.
- [x] Add a test proving no public registration route exists.
- [x] Implement login and logout.
- [x] Implement `mix users.create`.
- [x] Add authenticated route protection.
- [x] Define tenant isolation conventions.
- [x] Add ownership authorization tests.

**Acceptance criteria:**
- Users can authenticate with email and password.
- Users can be provisioned through the Mix task.
- Public registration is unavailable.
- Password reset and email confirmation flows are unavailable.
- Unauthenticated users cannot access protected pages.
- Users cannot access or modify another user's records.

**Phase 2 completion notes:**
- Authentication is password-only via `bcrypt_elixir`. The generated
  registration, password reset, email confirmation, magic-link, and account
  settings flows were removed together with their routes, modules, tests, and
  mailer plumbing.
- `mix users.create EMAIL [--password PASSWORD]` is the only provisioning path.
  Email uniqueness is case-insensitive through `COLLATE NOCASE` in SQLite.
- Session tokens expire after 14 days using the generator's standard policy.
- Isolation tests cover independent sessions, scope conventions, login/logout,
  and protected routes. Record-level isolation tests for applications, tags,
  status history, and tag associations are deferred to Phase 3 because those
  resources do not exist yet.

## Phase 3 — Core Domain

- [x] Implement JobApplication schema (including plain-text `company_name` and optional `recruiter_name` columns).
- [x] Implement ApplicationStatusHistory schema.
- [x] Implement Status schema and seed the 13 predefined statuses in a migration.
- [x] Implement Tag schema.
- [x] Implement ApplicationTag association.
- [x] Add database constraints and indexes.
- [x] Add uniqueness index for tag names (case-insensitive, per user), using `COLLATE NOCASE` (SQLite has no `citext`).
- [x] Add an index on `(user_id, company_name)` for filtering.
- [x] Implement Phoenix contexts.
- [x] Add domain tests.

**Acceptance criteria:**
- All entities can be created and retrieved.
- Associations work correctly.
- Ownership is enforced.
- Invalid records are rejected.
- Database constraints protect data integrity.

**Phase 3 completion notes:**
- Schemas: `JobApplications.JobApplication`, `JobApplications.Status`,
  `JobApplications.ApplicationStatusHistory`, `JobApplications.ApplicationTag`,
  and `Tags.Tag`.
- Contexts: `TrackMyJobEx.JobApplications` (applications, global status reads,
  history reads, tag associations) and `TrackMyJobEx.Tags`.
- Statuses are seeded by migration and shared globally. Applications default to
  `Interested`; status transitions and history creation remain for Phase 5.
- Database cascades: application deletion removes history and tag links; tag
  deletion removes tag links only.
- Domain tests cover validation, trimming, defaults, ordering, association
  linking/unlinking with `updated_at` touches, cascades, case-insensitive tag
  uniqueness, and cross-user isolation for applications and tags.

## Phase 4 — Job Application Management

- [x] Implement application listing.
- [x] Implement application creation.
- [x] Implement application editing.
- [x] Implement application details.
- [x] Implement application deletion.
- [x] Implement company and recruiter text fields (trimmed; blank recruiter stored as `NULL`).
- [x] Suggest previously used company and recruiter values in the form (`datalist`, current user's values only).
- [x] Implement inline tag creation from the application form.
- [x] Implement standalone tag management page (list, rename, delete).
- [x] Implement application-tag associations.

**Acceptance criteria:**
- Users can create and manage applications.
- New applications default to Interested.
- Company and recruiter are plain text fields with suggestions from the user's earlier entries.
- Applications support multiple tags.
- Application details display associated information.

**Phase 4 completion notes:**
- LiveViews: `ApplicationLive.Index`, `ApplicationLive.New`,
  `ApplicationLive.Edit`, `ApplicationLive.Show`, and `TagLive.Index`, all under
  the existing protected `live_session`. Navigation links for Applications and
  Tags are enabled.
- The list shows position, company, current status, creation date, and tags,
  newest first. Phase 6 filters, search, sorting, and pagination are not
  implemented yet.
- The shared `ApplicationForm` handles create/edit, company and recruiter
  `datalist` suggestions, existing-tag multi-select, and comma-separated inline
  tag creation. Suggestions and tag IDs are scoped to the current user.
- Context additions: `list_company_suggestions/1`,
  `list_recruiter_suggestions/1`, `new_application_changeset/2`,
  `create_application_with_tags/4`, `update_application_with_tags/5`,
  `set_application_tags/3`, and `Tags.get_tag_by_name/2`,
  `Tags.get_or_create_tag/2`, `Tags.change_tag/3`.
- Application creation/editing with tags is transactional. Unknown or
  other-user tag IDs roll back field and tag changes. Inline names reuse an
  existing tag case-insensitively and preserve its original casing.
- Details display all application fields, a safe external job-posting link,
  tags, timestamps, and read-only status history. Status changes remain Phase 5.
- Deletion requires confirmation, is a hard delete, and relies on database
  cascades for history and tag links. Tag deletion removes links only.
- Cross-user records behave as not found: contexts return/raise as before and
  LiveViews redirect to the list with an error flash.
- Phase 4 added 67 tests; the suite is 189 tests. `mix precommit` passes.

## Phase 5 — Application Status and History

- [x] Wire the seeded statuses (Phase 3) to applications and history (verified existing from Phase 3).
- [x] Set Interested as the default status (verified existing from Phase 3).
- [x] Create initial history record.
- [x] Implement status transitions (any status to any other).
- [x] Reject a change to the same status.
- [x] Implement optional status notes.
- [x] Implement transactional status updates.
- [x] Display application timeline.
- [x] Add status history tests.

**Acceptance criteria:**
- Every application has a current status.
- Every status change generates a history record.
- History records are append-only and removed only when their application is deleted.
- Status and history updates are atomic.
- Users can review the complete recruitment timeline.

**Phase 5 completion notes:**
- Tasks 5.1 and 5.2 were verified as already implemented in Phase 3: applications
  reference the seeded `statuses` table by foreign key, `new_application_changeset/2`
  assigns `Interested`, and client-supplied `status_id` values are ignored. No
  Phase 5 changes were needed for them.
- Application creation now inserts the application and its initial `Interested`
  history row (`previous_status_id` nil) in one `Ecto.Multi` transaction. The
  same applies to `create_application_with_tags/4`; an invalid tag rolls back
  the application, its initial history, and any tag links.
- `change_status/4` validates through `StatusChange` and then updates the
  application status and appends a history row in one `Ecto.Multi` transaction.
  Any status may follow any other. Same-status changes and unknown or missing
  statuses are rejected with changeset errors.
- Notes are optional, trimmed, blank values become `NULL`, and the maximum is
  2,000 characters. History is append-only: the context exposes reads only, with
  no create/update/delete API for individual rows.
- The application details page now includes a status-change form with an
  optional note and a chronological timeline showing each new status, the
  previous status when present, the change timestamp, and notes. `updated_at`
  changes on every status change.
- All reads and writes are scoped. Another user's application behaves as not
  found, including through the status-change form changeset and context
  function.
- Phase 5 added 14 tests (203 total), covering initial history creation,
  any-to-any transitions, same-status rejection, notes trimming and limits,
  ordering, `updated_at`, transactional rollback (including a forced history
  insert failure), append-only API checks, cross-user isolation, and LiveView
  status changes and timeline rendering. `mix precommit` passes.

## Phase 6 — Search and Usability

- [x] Implement search (use `LIKE` or `lower()`; SQLite has no `ILIKE`).
- [x] Implement status filters.
- [x] Implement company filter (dropdown of the user's existing values, case-insensitive match).
- [x] Implement recruiter filter (same approach).
- [x] Implement tag filters.
- [x] Implement sorting (created date and last update, ascending/descending).
- [x] Combine filters with AND; multiple selected tags use AND.
- [x] Keep search, filter, and sort state in the URL query string.
- [x] Improve empty states.
- [x] Improve responsive UI.
- [x] Paginate the application list (25 per page).

**Acceptance criteria:**
- Users can quickly locate applications.
- Multiple filters can be combined.
- The application remains usable with many records.

> The MVP is functionally complete after Phase 6.
> Phase 7 must be completed before release to real users.

**Phase 6 completion notes:**
- `TrackMyJobEx.JobApplications` owns the listing query through
  `list_applications_filtered/2`, which returns `:entries`, `:total_count`,
  `:page`, `:total_pages`, `:page_size`, `:filters`, and `:filtered?`.
  `normalize_filters/2` and `filter_options/1` support the LiveView without
  duplicating filtering rules, and `page_size/0` exposes the 25-per-page
  constant.
- URL parameter contract: `q` (search), `status` (status slug), `company`,
  `recruiter`, `tags[]` (tag ids), `sort` (`created` or `updated`),
  `direction` (`asc` or `desc`), and `page`. Defaults (`created`, `desc`, page 1)
  and blank values are omitted from generated URLs. Unknown values fall back to
  the defaults, and malformed pages clamp to the valid range.
- Search uses `lower(...) LIKE ? ESCAPE '\'` against position and company name.
  `%`, `_`, and `\` in the search term are escaped so they match literally.
  Status filtering uses the status slug; company and recruiter filters match
  the dropdown value case-insensitively and exactly.
- Multiple filters combine with `AND`. Multiple tags also use `AND`: the query
  groups tag links by application and requires the link count to equal the
  number of selected tags. Tag ids are filtered through the current user's tags
  first, so another user's ids are ignored rather than widening results.
- Sorting is whitelisted (created date or last update, ascending or descending)
  with an `id` tiebreaker for deterministic pagination. Pagination uses
  `limit`/`offset` with 25 per page, and a page beyond the last page resolves to
  the last page.
- `ApplicationLive.Index` stays thin: `handle_params/3` loads the current query
  state, filter changes and sort-direction toggles `push_patch` to canonical
  URLs, and the template uses `<.link patch={...}>` for pagination and clearing
  filters. Company/recruiter/status/tag options come from the context and are
  limited to the current user.
- Empty states are distinct: `#applications-empty` (no applications yet, with a
  create call to action) and `#applications-no-matches` (filters are active but
  nothing matches, with a clear-filters action). The filter bar is hidden when
  the user has no applications at all.
- The filter bar, list rows, summary, and pagination use responsive Tailwind
  classes (single column on small screens, multi-column on larger ones). No new
  dependencies or Tailwind configuration were added.
- Phase 6 added 28 tests (231 total): context tests for search, wildcard
  escaping, each filter, combined filters, tag AND semantics, dropdown values,
  sorting in both directions and both fields, pagination boundaries and
  clamping, invalid parameter handling, and cross-user isolation; LiveView tests
  for searching, each filter, tag AND filtering, sorting toggles, pagination
  navigation, URL-restored state, deletion under active filters, and both empty
  states. `mix precommit` passes.

## Phase 7 — Production Readiness

- [x] Security review. Findings and accepted risks are recorded in
  `docs/SECURITY.md`; cookie flags, HSTS, URL safety, and dependency audit were
  verified.
- [x] Tenant isolation review. Every user-owned context function takes a
  `%Scope{}` and the resource × operation matrix is in `docs/SECURITY.md`.
- [x] Query performance and SQLite concurrency review (busy timeout, pool size).
  `EXPLAIN QUERY PLAN` confirms index-backed listing, filter, history, and tag
  queries; production WAL/foreign-key/busy-timeout/pool settings are documented.
- [x] Configure the production SQLite database file on a persistent volume.
  `DATABASE_PATH`/`DATA_DIR`, parent-directory creation, and WAL sidecar
  handling are implemented and verified against a temporary production path.
  Physical volume provisioning and permissions remain operator-only.
- [x] Configure HTTPS. `force_ssl`, HSTS, proxy-header handling, and secure
  cookies are configured and verified on a production release. DNS and the TLS
  certificate remain operator-only.
- [x] Configure logging and monitoring. Production logging is `:info` with
  request ids and no SQL parameters; `GET /health` returns `200 ok` or
  `503 unavailable`. External log aggregation and alerting remain operator-only.
- [x] Configure backups (SQLite online backup) and test a restore.
  `scripts/backup_sqlite.sh` and `scripts/restore_sqlite.sh` use `sqlite3
  .backup`; a seeded backup was restored with matching counts, matching schema,
  and `integrity_check: ok`. Scheduling, encryption, and off-site copies remain
  operator-only.
- [x] Configure deployment pipeline. A hardened multi-stage Dockerfile, release
  scripts, and GitHub Actions CI (format, warnings-as-errors, Credo, tests) are
  in place. Publishing and deploying to a real environment remain operator-only.
- [x] Run end-to-end tests. `test/track_my_job_ex_web/end_to_end_test.exs` drives
  login, create with tags, status/history, filters, pagination, sorting,
  cross-user isolation, and delete cascades through the real router/LiveViews.
- [x] Document deployment. `docs/DEPLOYMENT.md` covers prerequisites,
  environment variables, release/Docker builds, migrations, persistent storage,
  HTTPS, health, logging, backups with verified restore output, rollback, CI,
  and the operator checklist.

**Acceptance criteria:**
- Application deploys successfully. (Verified locally as a production release
  boot; a real environment deploy requires operator credentials and DNS.)
- Production configuration is secure. (Cookie flags, force_ssl, HSTS, secrets
  handling, and non-root container verified.)
- Backups are configured and a restore has been tested. (Scripted and verified
  locally; scheduling/off-site storage is operator-only.)
- Critical workflows work in production. (End-to-end test plus production
  release boot.)
- Tenant isolation tests pass. (Cross-user read/list/update/delete/associate
  tests pass for applications, tags, history, and tag links.)

**Phase 7 completion notes:**
- Security: production session and remember-me cookies set `HttpOnly`,
  `Secure`, and `SameSite=Lax`; `force_ssl` uses `X-Forwarded-Proto`, one-year
  HSTS, and excludes `/health` and localhost. Job URLs render only through
  `Formatters.safe_http_url/1`. Database files, sidecars, `.env*`, backups, and
  release artifacts are gitignored. `mix hex.audit` reports no retired or
  advisory packages.
- Tenant isolation: every user-owned query is scoped through
  `current_scope.user.id`; there are no unscoped application/tag getters.
  Association ids are re-fetched through the scope before linking and roll back
  on failure. `docs/SECURITY.md` contains the full resource × operation matrix
  and test locations.
- SQLite/performance: production uses WAL, foreign keys, a 5-second busy
  timeout, pool size 5, and `queue_target: 50`/`queue_interval: 1000`.
  Migration `20261116130000` adds `(user_id, status_id)`,
  `(user_id, recruiter_name)`, `(user_id, inserted_at)`, `(user_id, updated_at)`,
  NOCASE company/recruiter indexes, `(application_id, changed_at)` history, and
  `(tag_id, application_id)` tag-link indexes. Company/recruiter filters now use
  `COLLATE NOCASE`, and `EXPLAIN QUERY PLAN` confirms index use for listing,
  filters, search, history, tag links, suggestions, and the tag AND filter.
- Production storage: `DATABASE_PATH` defaults to
  `${DATA_DIR:-/data}/track_my_job_ex/track_my_job_ex.db`; its parent directory
  is created on boot. The release was booted against a temporary production path
  and served `/health` with `200 ok`.
- Backups: online `sqlite3 .backup` scripts verify `PRAGMA integrity_check` and
  checkpoint the copy. A seeded backup was restored to a separate path;
  users=1, applications=1, history=1, tags=1, tag links=1, statuses=13, with a
  matching schema and `integrity_check: ok`.
- Deployment: `mix phx.gen.release --docker` scaffolding plus
  `TrackMyJobEx.Release.migrate/0`, `bin/migrate`, and `bin/server`. The
  Dockerfile is multi-stage, runs as `nobody`, and uses `tini`. GitHub Actions
  runs formatting, warnings-as-errors compilation, Credo strict, and the full
  test suite. `MIX_ENV=prod mix release` builds and boots successfully.
- Testing: Phase 7 added 10 tests (241 total, up from 231), covering health,
  safe URL schemes, session cookie flags, cross-user tag association/filter
  isolation, and a full end-to-end workflow. `mix precommit` passes.
- Operator blockers: real domain/DNS/TLS, persistent volume provisioning and
  permissions, production secrets, external monitoring/log aggregation, and
  scheduled/off-site/encrypted backups. See `docs/DEPLOYMENT.md`.

---

## UI Refresh (post-Phase 7)

Presentation-only refresh; no product scope or behavior change.

- [x] Audit every screen and agree on the design direction (palette, type,
  status families, layout).
- [x] Add design tokens, a single light theme, and the app shell.
- [x] Refresh the application list, details, create/edit form, tag page, login,
  and dashboard.
- [x] Replace native confirmation dialogs with accessible modals.
- [x] Validate every screen at a 390px-wide viewport and run `mix precommit`.

**Notes:** The generator's theme toggle and dark theme were removed in favour of
one light theme. Tag filters and the form tag picker are checkbox chips with the
same container ids. Confirmation is now a two-step modal flow. Contexts, schemas,
migrations, URL contracts, ownership rules, and flash strings are unchanged. See
`SESSION.md` for the design tokens, status families, and per-screen summary.

---

## Phase 8 — Resume Management

- [x] Add `resumes` and `resume_tags` tables with foreign keys, cascades, and indexes.
- [x] Implement the `Resume` schema and validation (title, body, email, optional contact fields, URLs).
- [x] Implement the scoped `Resumes` context with email prefill, CRUD, and tag associations.
- [x] Implement the resume listing (most recently updated first).
- [x] Implement resume creation and editing with existing and inline tags.
- [x] Implement resume details with safe links and confirmation-gated deletion.
- [x] Add Resumes navigation and dashboard entry, and update tag deletion copy/cascades.
- [x] Add a Mix task that creates a simple resume for an existing user.
- [x] Add context, isolation, and LiveView tests; document the phase.

**Acceptance criteria:**
- Users can keep many independent resumes, each with a title and timestamps.
- New resumes prefill the email from the signed-in user's account; the value stays editable.
- Resume tags reuse the existing per-user tag vocabulary, support inline creation, and validate ownership.
- Resume list, details, edit, and delete flows work and are owner-scoped.
- Cross-user reads, lists, updates, deletes, and tag associations behave as not found or are rejected.
- `mix precommit` passes and the suite grows to cover the new resource.

**Phase 8 completion notes:**
- Data model: `resumes` stores the title, body, email, optional full name,
  headline, phone, and location, the three optional URLs, `user_id`, and
  timestamps. `resume_tags` joins resumes to the existing `tags` table with
  `(resume_id, tag_id)` uniqueness, cascades on both sides, and a
  `(tag_id, resume_id)` lookup index.
- Context: `TrackMyJobEx.Resumes` takes `%Scope{}` first everywhere, scopes
  reads and writes by `scope.user.id`, and supports list/get/get!/create/
  create-with-tags/change/update/update-with-tags/set-tags/delete and
  `list_resume_tags/2`. `new_resume_changeset/2` assigns the owner and prefills
  the email from the signed-in user; a client `user_id` is never cast.
- Tags: resumes reuse `TrackMyJobEx.Tags` through the same fetch/reuse/validate
  rules as applications. Selecting another user's tag id or an invalid id rolls
  back the resume and its tag links. Inline names reuse an existing tag
  case-insensitively and keep its original casing.
- Validation: title (255), body (50,000), and email (255) are required; the
  email uses the authentication regex (an `@`, no spaces/commas/semicolons).
  Optional text and URLs are trimmed, blank values become `NULL`, and the three
  URLs require an absolute `http`/`https` URL with a host.
- UI: `ResumeLive.Index/New/Edit/Show` under the protected `live_session`, plus
  the shared `ResumeForm`. The index orders by most recently updated and shows
  title, name/headline, tags, and the updated timestamp. Details render the body
  with preserved line breaks, contact values, safe links, tags, and timestamps,
  and delete through the existing confirmation modal. Navigation and the
  dashboard link to Resumes; the tag page now states that deletion affects
  applications and resumes.
- Tests: Phase 8 added 47 tests (295 total): 25 context/isolation tests, 15
  LiveView tests, and 7 Mix task tests, covering prefill, validation, tag
  creation/reuse and rollback, ordering, list/isolation, edit, safe links, the
  confirmation-gated delete, and CLI resume creation. `mix precommit` passes.
- Mix task: `mix resumes.create EMAIL [--title TITLE]` resolves an existing user
  through `Accounts.get_user_by_email/1`, derives ownership with
  `Scope.for_user/1`, and creates a simple resume through the scoped context.
  The email is prefilled from the account and the body starts as a short
  editable outline. Unknown users, blank titles, and invalid arguments fail with
  a clear message and a non-zero exit status.
- Deliberately not done: no application links, file uploads, PDF generation,
  version chains, version comparison, default resume flag, filters, or
  pagination for resumes.

## Phase 9 — MCP Server

- [x] 9.1 Add `phantom_mcp` dependency, MIME `sse` type, `:mcp` pipeline, and
  `/mcp` route forwarding to `Phantom.Plug`.
- [x] 9.2 Add `mcp_tokens` table, `TrackMyJobEx.Accounts.MCPToken` schema, and
  scoped create/list/get/revoke plus global verification in `Accounts`.
- [x] 9.3 Add `mix mcp.tokens.create|list|revoke` tasks.
- [x] 9.4 Implement `connect/2` authentication and tenant scope derivation.
- [x] 9.5 Implement read tools: `applications_list`, `applications_get`,
  `applications_status_history`, `resumes_list`, `resumes_get`, `tags_list`,
  `statuses_list`.
- [x] 9.6 Implement application write tools: `applications_create`,
  `applications_update`, `applications_delete`, `applications_change_status`.
- [x] 9.7 Implement resume write tools: `resumes_create`, `resumes_update`,
  `resumes_delete`.
- [x] 9.8 Add context, auth, tool, and Mix task tests; update docs.

**Acceptance criteria:**
- An MCP client authenticates with `Authorization: Bearer tmj_<prefix>_<secret>`.
- Unauthenticated or invalid requests return 401 with a `WWW-Authenticate`
  challenge; disallowed browser origins return 403.
- All 14 tools operate only on the token owner's records; another user's ids
  behave as not found.
- Application status changes append history atomically.
- Tag ids are validated against the owner; inline names reuse existing tags.
- `mix precommit` passes.

**Phase 9 completion notes:**
- Dependency: `phantom_mcp ~> 0.8.0` (MIT) plus `uuid_v7` (transitive),
  justified by the MCP framing/transport. `Phantom.Tracker` added to the
  application supervision tree.
- Data model: `mcp_tokens` stores `name`, `token_prefix` (unique), `token_hash`
  (SHA-256, 32 bytes), `last_used_at`, `expires_at`, `user_id` (FK cascade),
  and timestamps. Plaintext is never stored.
- Context: `TrackMyJobEx.Accounts` owns `create_mcp_token/2`, `list_mcp_tokens/1`,
  `get_mcp_token/2`, `revoke_mcp_token/2`, and the global
  `get_user_by_mcp_token/1` authentication lookup. `last_used_at` is refreshed
  at most once every five minutes.
- Router: `TrackMyJobExWeb.MCP.Router` uses `Phantom.Router` with 15 tools (including
  `account_get`) and `connect/2` returning `{:unauthorized, %{...}}` for bad
  credentials. Tools live in `TrackMyJobExWeb.MCP.Tools`; serialization in
  `TrackMyJobExWeb.MCP.Serializer`.
- Mix tasks: `mix mcp.tokens.create EMAIL --name NAME [--expires-in DAYS]`,
  `mix mcp.tokens.list EMAIL`, `mix mcp.tokens.revoke EMAIL TOKEN_ID`.
- Tests: 14 context tests, 9 auth tests, 13 tool tests, 11 Mix task tests
  (342 total). `mix precommit` passes.

## Phase 10 — MCP Token Management UI

- [x] Add `McpTokenLive.Index` listing the signed-in user's tokens with name,
  prefix, created/last-used/expires timestamps, and a revoke action.
- [x] Add a create form (name, optional expiry in days) that shows the
  plaintext token once in a dismissible panel.
- [x] Add a confirmation-gated revoke flow.
- [x] Add the `/mcp-tokens` route under the authenticated `live_session` and a
  navigation link.
- [x] Update `PRODUCT.md` and `TASKS.md`.

**Acceptance criteria:**
- A signed-in user can create, list, and revoke their own MCP tokens.
- The plaintext is displayed only at creation time.
- Another user's tokens are never visible or revocable.
- `mix precommit` passes.

**Phase 10 completion notes:**
- LiveView: `TrackMyJobExWeb.McpTokenLive.Index` uses a plain list assign (not a
  stream) for reliable updates; create shows the plaintext in a dismissible
  amber panel; revoke uses the shared confirmation modal.
- Route: `live "/mcp-tokens", McpTokenLive.Index, :index` under the
  authenticated `live_session`; nav link id `#nav-mcp-tokens`.
- Tests: 4 LiveView tests covering empty state, create + one-time display,
  cross-user isolation, and confirmation-gated revoke (346 total).
- `mix precommit` passes.

**Acceptance criteria:**
- A signed-in user can create, list, and revoke their own MCP tokens.
- The plaintext is displayed only at creation time.
- Another user's tokens are never visible or revocable.
- `mix precommit` passes.

## Phase 11 — Application Budget Range

- [x] Add `budget_min` and `budget_max` integer columns to `job_applications`.
- [x] Add fields, validation (non-negative, min <= max), and blank handling to
  `JobApplication`.
- [x] Surface the budget range in the application form and details page.
- [x] Include `budget_min`/`budget_max` in the MCP serializer and tools.
- [x] Update `PRODUCT.md` and `TASKS.md`.

**Acceptance criteria:**
- Applications can store an optional minimum and maximum budget in whole units.
- Validation rejects negative values and a maximum below the minimum.
- Blank inputs are stored as `NULL`.
- `mix precommit` passes.

**Phase 11 completion notes:**
- Migration: `20261118181200_add_budget_to_job_applications.exs` adds two
  nullable integer columns.
- Schema/changeset: `budget_min`/`budget_max` are cast and validated; blank
  strings are normalized to `nil` before casting so empty inputs do not
  produce "is invalid" errors.
- UI: a Budget section in `ApplicationForm` and a budget span on the
  application details page.
- MCP: `budget_min`/`budget_max` added to `applications_create` and
  `applications_update`, and to the serializer.
- Tests: 347 total (no new tests added; existing suites cover the new columns
  through the changeset). `mix precommit` passes.

---

## Phase 12 — Application Start Date, Ghosted Status, and Archiving

- [x] Add `start_date` (date) and `archived_at` (utc_datetime) columns to
  `job_applications`, plus an index on `(user_id, archived_at)`.
- [x] Seed the `ghosted` status (position 14).
- [x] Add `start_date` to the schema and changeset (blank normalized to nil).
- [x] Add `archive_application/2` and `unarchive_application/2` to the
  `JobApplications` context.
- [x] Filter archived applications out of the default listing; add an
  `archived` filter (active/archived/all) to `list_applications_filtered/2`.
- [x] Surface the start date and archive/unarchive actions in the application
  UI and the archived filter in the list.
- [x] Include `start_date` and `archived_at` in the MCP serializer and add
  `applications_archive`/`applications_unarchive` tools.
- [x] Update `PRODUCT.md`, `TASKS.md`, and `SESSION.md`.

**Acceptance criteria:**
- Applications can store an optional start date.
- `ghosted` is available as a predefined status.
- Archived applications are hidden by default and reachable via a filter.
- Archiving is reversible and touches `updated_at`.
- `mix precommit` passes.

**Phase 12 completion notes:**
- Migration: `20261118183009_add_start_date_archived_and_ghosted_status.exs`.
- Context: `archive_application/2`, `unarchive_application/2`; `archived`
  normalized to `:active`/`:archived`/`:all` in `normalize_filters/2`.
- UI: start date on the form/details, archive/unarchive buttons on details,
  archived filter select on the list.
- MCP: `start_date` on create/update, plus `applications_archive` and
  `applications_unarchive` tools.
- Tests: the seeded-status count updated to 14; 347 total. `mix precommit`
  passes.

## Phase 13 — Admin Role and User Management

- [x] Add `is_admin` boolean column to `users` (default false).
- [x] Add `Scope.admin?/1` and admin-gated `Accounts` functions: `list_users/1`,
  `create_user/2`, `delete_user/2`, `set_user_admin/3`, `list_all_mcp_tokens/1`,
  `create_mcp_token_for_user/3`, and admin-aware `revoke_mcp_token/2`.
- [x] Add `--admin` flag to `mix users.create`.
- [x] Add `AdminLive.Index` (user management) and `AdminLive.Tokens` (cross-user
  MCP token management) with routes and a nav link visible to admins.
- [x] Add admin LiveView tests.
- [x] Update `PRODUCT.md`, `TASKS.md`, and `SESSION.md`.

**Acceptance criteria:**
- A user can be an administrator or a regular user.
- Administrators can list, create, and delete users (not themselves).
- Administrators can list, create, and revoke MCP tokens for any user.
- Non-administrators cannot access admin pages or functions.
- `mix precommit` passes.

**Phase 13 completion notes:**
- Migration: `20261118190157_add_is_admin_to_users.exs`.
- Context: admin functions return `{:error, :unauthorized}` for non-admins.
- UI: `/admin` and `/admin/tokens`, nav link shown only to admins.
- Tests: 2 admin LiveView tests (349 total). `mix precommit` passes.

---

## Phase 14 — OAuth for MCP

- [x] Publish OAuth protected-resource and authorization-server metadata.
- [x] Add public-client Dynamic Client Registration with safe redirect URI validation.
- [x] Implement Authorization Code with PKCE (`S256`) and an authenticated consent screen.
- [x] Issue resource-bound, short-lived access tokens and rotating refresh tokens.
- [x] Add OAuth token revocation and accept OAuth tokens alongside existing PATs.
- [x] Add OAuth flow, audience, PKCE, metadata, registration, refresh, and revocation tests.
- [x] Update `PRODUCT.md`, deployment/security documentation, and this handoff.

**Acceptance criteria:**
- ChatGPT can discover the OAuth server from `/mcp` and register as a public client.
- Authorization requires a signed-in user, explicit consent, and PKCE.
- Authorization codes are single-use; redirect URIs are exact matches; tokens are bound to the MCP resource.
- OAuth access tokens expire; refresh tokens rotate and can be revoked.
- PATs continue to work unchanged.
- `mix precommit` passes.

**Phase 14 completion notes:**
- OAuth metadata is served at `/.well-known/oauth-protected-resource/mcp` and
  `/.well-known/oauth-authorization-server`. The MCP 401 challenge advertises
  the resource metadata URL and `job-tracker` scope.
- DCR creates public clients only (`token_endpoint_auth_method: none`), limits
  redirect URI count and length, and allows HTTPS or loopback HTTP callbacks.
  Authorization requires exact registered redirect matching.
- The consent endpoint uses the existing authenticated browser session and CSRF
  protection. Authorization codes expire after 5 minutes, are stored hashed,
  and are single-use. PKCE S256 is required.
- Opaque access tokens live 10 minutes; refresh tokens are rotated and expire
  after 30 days. Both are hashed at rest and bound to the client and canonical
  MCP resource. PATs remain accepted at `/mcp`.
- `MCP_RESOURCE_URL` can override the production default `https://PHX_HOST/mcp`.
  Public DCR has no app-level rate limiter; rate limiting belongs at the proxy.
- Tests cover discovery, DCR constraints, authorization/consent, PKCE, resource
  binding, code replay, refresh rotation/replay, revocation, and PAT
  compatibility. `mix precommit` passes with 354 tests.

---

## Phase 15 — Beta UI Refresh

- [x] Crop the supplied logo into a wordmark and icon asset; update the favicon.
- [x] Apply the beta brand, shared responsive shell, and visual tokens across app pages.
- [x] Refresh the login and MCP OAuth consent surfaces.
- [x] Save UI decisions and add the application-list screenshot to README.
- [x] Run `mix precommit`.

**Acceptance criteria:**
- All application pages, login, and OAuth consent display the beta visual identity.
- The screenshot and UI decisions are documented in the repository.
- `mix precommit` passes.

**Phase 15 completion notes:**
- The supplied source artwork remains at the repository root. Cropped wordmark,
  icon, and favicon assets are served from `priv/static`.
- The existing application flows and one-light-theme product behavior are unchanged.
- `design-system/job-tracker/MASTER.md` records the brand, layout, accessibility,
  and scope decisions; README embeds the 1440×1000 application-list screenshot.
- `mix precommit` passes with 354 tests; Credo strict reports no issues.

---

## Phase 16 — UI v2 Palette and Icon Theme

- [x] Replace the cobalt UI palette with evergreen and amber tokens across app, login, and OAuth.
- [x] Switch Heroicons to solid by default while retaining explicit outline/mini variants.
- [x] Record v2 design decisions and update the README screenshot.
- [x] Run `mix precommit` and verify the refreshed UI in a browser.

**Acceptance criteria:**
- Shared pages, login, and OAuth consent use the v2 palette.
- All default Heroicons use the solid style; status colors and product behavior remain unchanged.
- README shows the v2 screenshot and links the current design decisions.
- `mix precommit` passes.

**Phase 16 completion notes:**
- Evergreen and amber tokens replace the cobalt palette. Solid 24px Heroicons are the default; explicit outline/mini variants remain available.
- `design-system/job-tracker/MASTER.md` records v2 choices; README embeds a fresh 1365×768 capture of the current application list from port 4001.
- Browser proof covered login and applications at desktop, and the application list at 375px with no page-level horizontal overflow.
- `mix precommit` passes with 354 tests; Credo strict reports no issues.

---

## Phase 17 — Temporary Password Change

- [x] Add a persisted temporary-password flag, default false.
- [x] Require a password change before granting a session to flagged users.
- [x] Require matching new-password and confirmation fields on the login page.
- [x] Let administrators set/clear the flag and set it during user creation.
- [x] Refresh the admin user-management form and list presentation.
- [x] Run `mix precommit` and update the session handoff.

**Acceptance criteria:**
- Flagged users cannot receive an authenticated session until changing their
  password.
- The new password follows existing validation rules and confirmation matches.
- Successful password change clears the flag and signs in the user.
- Administrators can set and clear the flag; non-admin users cannot.
- `mix precommit` passes.

**Assumption:** A flagged user submits their current password, then the same
login page displays the required change prompt. The user re-enters the current
password with the new password and confirmation; no pre-authentication session
is issued in between.

---

## MCP lane

The MCP work below was developed on `feat/mcp-oauth-connections` and merged into
the UI branch afterwards. That lane numbered its own phases independently, so
Phases 15 and 16 appear twice; each section keeps the numbering used in its
commit messages.

## Phase 15 — Unified MCP Access Management

- [x] Rename the navigation label from “MCP Tokens” to “MCP” while retaining
  the `/mcp-tokens` route.
- [x] List the signed-in user's OAuth connections alongside personal access
  tokens, one row per OAuth token family/client authorization.
- [x] Add confirmation-gated, owner-scoped revocation for an OAuth connection,
  invalidating its access and refresh credentials.
- [x] Add tests for OAuth listing, revocation, and cross-user isolation; update
  product and session documentation.
- [x] Verify with `mix precommit`.

**Assumptions:** An OAuth connection is represented by a token family, not
individual rotating access/refresh token rows. Re-authorizing the same OAuth
client creates a separate connection, which can be revoked independently.

**Implementation notes:** The existing OAuth connection persistence is queried
through scoped `OAuth.list_connections/1` and `OAuth.revoke_connection/2`
functions. The page lists the registered client name, authorization date, and
latest credential expiry; no credential material is exposed. OAuth revocation
marks every unrevoked token row in the family as revoked. The route remains
`/mcp-tokens`.

## Phase 16 — PORT-aware Development OAuth Issuer

- [x] Derive the development OAuth issuer from `PORT`, with a trailing slash
  for exact issuer matching.
- [x] Allow `MCP_OAUTH_ISSUER_URL` and `MCP_RESOURCE_URL` to override
  development defaults.
- [x] Build OAuth metadata endpoint URLs safely when the issuer has a trailing
  slash.
- [x] Test metadata using a slash-terminated issuer and document the settings.
- [x] Verify with `mix precommit`.

**Assumption:** In development, absent an explicit issuer override, the issuer
is `http://localhost:$PORT/`. Production continues to derive it from
`PHX_HOST` unless `MCP_OAUTH_ISSUER_URL` is set.

## Development Rules

1. Work on one task at a time.
2. Do not mark tasks complete without implementation and verification.
3. A task is verified only when `mix format --check-formatted` and `mix test` pass (plus `mix credo` once configured).
4. Update this file whenever task progress changes.
5. Commit locally when a task group (for example 1.2 Database) is complete and verified. Use the message format `Phase N.M: <short description>`. The commit must include the TASKS.md update.
6. Never push to a remote. Never amend or rewrite earlier commits; fix problems with a new commit.
7. Never commit with failing tests. Do not leave uncommitted work at the end of a session.
8. When a phase is complete, verify its acceptance criteria, update SESSION.md, commit, and stop for review before starting the next phase.
9. Update SESSION.md before ending any session: what was done, assumptions made, blockers, and the exact next task.
10. Do not introduce features outside PRODUCT.md without explicit approval.
11. Report blockers and assumptions instead of silently making significant product decisions.
12. If the working tree has uncommitted changes you did not make, stop and ask.

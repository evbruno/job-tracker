# Job Tracker — Tasks

`PRODUCT.md` and the linked files in `docs/product/` define the requirements.
This file tracks current work and acceptance criteria. Completed implementation
history is available in Git; do not use old phase notes as a competing product
specification. `SESSION.md` records the current handoff.

## Current status

- **Completed task:** Phase 32 — added owner-scoped resume linking to MCP
  application create/update tools and included the linked resume summary in
  application responses.
- **Acceptance criteria:**
  - [x] MCP can link a caller-owned resume on application create and update.
  - [x] Omitting `resume_id` on update preserves the existing link;
    `clear_resume: true` removes it.
  - [x] Applications expose the linked resume's ID and title, or `null`.
  - [x] Attempts to link another user's resume fail without changing the
    application.
  - [x] MCP contract documentation and tests cover the new behavior.
  - [x] `mix precommit` passes (448 tests).
- **Previous completed task:** Phase 31 — extended the existing MCP `account_get`
  tool with owner-scoped User Config profile fields, effective email fallback,
  and cross-user tests. No second tool or print CSS exposure.

## Phase 30 — acceptance record

- [x] User Config and resume forms expose the same shared fields: email, full
  name, headline, phone, location, LinkedIn, GitHub, and portfolio.
- [x] New resumes prefill those values; User Config email takes precedence
  over account email, and fields remain editable.
- [x] **Save** changes defaults only. **Save and Update All Resumes** confirms
  overwrites and blank clearing, then saves config and updates every owned
  resume in one transaction. Cancel changes neither. Blank email falls back
  to account email; other blank shared values clear resume fields.
- [x] Resume-list rows offer separate accessible view and print actions.
- [x] Context, LiveView, and cross-user isolation tests added; `mix precommit`
  passed at the last handoff.

## Completed milestones

- Phases 1–7: foundation, authentication, scoped application/tag domain,
  status history, listing, and production-readiness groundwork.
- Phases 8–14: resumes, MCP/PATs, admin, archiving, and OAuth.
- Phases 15–26: UI iterations, temporary passwords, timezone-aware
  application-list timestamps, fit/type, mobile improvements, and coverage.
  Separate UI and MCP work historically reused phase numbers 15 and 16.
- Phase 27: PostgreSQL runtime and one-time SQLite import.
- Phase 28: Markdown, application materials, and User Config.
- Phase 29: standalone resume printing.
- Phase 30: User Config shared email, bulk resume sync, and resume-list actions.
- Phase 31: MCP `account_get` returns the authenticated user's shared profile.

## Development rules

1. Work on one agreed task group at a time on an isolated branch/worktree.
   Before changing a feature, read its `docs/product/` specification.
2. Do not mark work complete without satisfying its acceptance criteria and
   passing `mix precommit` (warnings-as-errors compilation, dependency check,
   formatting, strict Credo, and tests).
3. Update the active task here when progress changes. At each handoff, replace
   `SESSION.md` with the current state: done, verification, decisions not
   already in product docs, blockers, and exact next action.
4. Commit locally one verified task group at a time using
   `Phase N.M: <description>`; include task documentation where applicable.
   Do not commit failing tests. Never push, amend, or rewrite history without
   explicit authorization to open or update a PR.
5. If you encounter pre-existing uncommitted changes, investigate and preserve
   them. Report blockers, conflicts, and significant assumptions rather than
   silently deciding product scope.
6. Stop for review at phase boundaries. Follow `AGENTS.md` for the detailed
   ownership, route, and PR-check requirements.

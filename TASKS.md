# Job Tracker — Tasks

`PRODUCT.md` and the linked files in `docs/product/` define the requirements.
This file tracks current work and acceptance criteria. Completed implementation
history is available in Git; do not use old phase notes as a competing product
specification. `SESSION.md` records the current handoff.

## Current status

- **Last completed feature:** Phase 30 — User Config and Resume Field Sync.
- **Next task:** Review the verified Phase 30 changes and any open PR feedback;
  do not start a new feature without an agreed scope. Verify the branch, working
  tree, and PR/check state before reporting readiness.
- **Verification at last handoff:** `mix precommit` passed with 442 tests on an
  isolated PostgreSQL test database (2026-12-10). Re-run after any change.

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

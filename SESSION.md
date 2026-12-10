# Job Tracker — Current Handoff

Replace this snapshot at each handoff; do not append a session log. Git and
pull requests retain implementation history. Promote lasting product decisions
to `PRODUCT.md` or the relevant `docs/product/` specification.

## State (2026-12-10)

- **Branch:** `add-tidewave`.
- **Last completed feature:** Phase 30 — shared User Config/resume fields,
  confirmation-gated bulk resume sync, and distinct view/print resume-list
  actions. Recent PR #11 feedback was addressed locally; PR/check status has
  not been verified here.
- **Current work:** Documentation cleanup: feature specifications moved into
  `docs/product/`; `PRODUCT.md`, `AGENTS.md`, and `TASKS.md` shortened and
  reconciled with the PostgreSQL and Phase 30 state. The Tidewave guidelines
  remain in `AGENTS.md` immediately before Ownership.
- **Verification:** `mix precommit` passed (442 tests) for the documentation
  cleanup using the isolated `track_my_job_ex_test_docs_cleanup` PostgreSQL
  database. The default shared test database has a pre-existing duplicate
  `user_configs.email` column and could not run migrations.
- **Next action:** Review the committed documentation cleanup. No push or
  deployment without the user's authorization.

## Active blockers / decisions

- No new product scope was approved. Current requirements live in
  `PRODUCT.md` and its linked feature specifications. Historical SQLite
  deployment instructions are not current: PostgreSQL is the runtime database;
  SQLite is only a one-time import source.
- Production provisioning, credentials, DNS/TLS, monitoring, and scheduled
  backups remain operator responsibilities. Consult `docs/DEPLOYMENT.md`
  rather than historical session notes; review that guide against the current
  PostgreSQL deployment before release.

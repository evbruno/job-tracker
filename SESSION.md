# Job Tracker — Current Handoff

Replace this snapshot at each handoff; do not append a session log. Git and
pull requests retain implementation history. Promote lasting product decisions
to `PRODUCT.md` or the relevant `docs/product/` specification.

## State (2026-12-11)

- **Branch:** `phase-31-account-get-profile-pr` (based on `origin/main`; the
  earlier local navigation commit was kept out of this branch).
- **Completed feature:** Phase 31 — existing MCP `account_get` returns ID,
  effective email, and all shared User Config profile fields; unset fields
  return null. Print CSS remains excluded.
- **Verification:** `mix precommit` passed (445 tests) with isolated PostgreSQL
  database `track_my_job_ex_test_account_profile`.
- **Pull request:** [#17](https://github.com/evbruno/job-tracker/pull/17).
  CI passed after opening the PR; recheck after further updates.
- **Next action:** Review PR #17. Do not deploy without authorization.

## Active blockers / decisions

- Tidewave tools were not available in the session; verification used project
  tests and `mix precommit`.
- Production provisioning, credentials, DNS/TLS, monitoring, and scheduled
  backups remain operator responsibilities. Consult `docs/DEPLOYMENT.md`.

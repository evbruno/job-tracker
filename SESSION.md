# Job Tracker — Current Handoff

Replace this snapshot at each handoff; do not append a session log. Git and
pull requests retain implementation history. Promote lasting product decisions
to `PRODUCT.md` or the relevant `docs/product/` specification.

## State (2026-12-24)

- **Branch:** `phase-32-mcp-application-resume-link` in the
  `mcp-application-resume-link` worktree.
- **Completed feature:** Phase 32 — MCP application create/update tools link
  caller-owned resumes; application responses return the linked resume ID and
  title, or `null`. Updates omit `resume_id` to preserve the link and set
  `clear_resume: true` to remove it.
- **Verification:** `mix precommit` passed (448 tests); targeted MCP tool tests
  passed (20 tests).
- **Next action:** Review the changes on `phase-32-mcp-application-resume-link`.
  Do not push or deploy without authorization.

## Active blockers / decisions

- Tidewave tools were not available in the session; verification used project
  tests and `mix precommit`.
- Production provisioning, credentials, DNS/TLS, monitoring, and scheduled
  backups remain operator responsibilities. Consult `docs/DEPLOYMENT.md`.

# MCP Access

The app exposes applications and resumes through Streamable HTTP at `/mcp`
using Phantom MCP (`phantom_mcp`); no stdio transport. Tools provide full CRUD
for applications and resumes, plus read-only `account_get`, `tags_list`, and
`statuses_list`. Status changes append history atomically. Destructive
single-record delete tools take an explicit record ID and carry
`destructiveHint`; no bulk delete tool is provided.

## Authentication

- Personal access tokens (PATs) use
  `Authorization: Bearer tmj_<prefix>_<secret>`. They are created, listed, and
  revoked via `mix mcp.tokens.create|list|revoke`. Store only a SHA-256 hash and
  public prefix; show plaintext once. Tokens are revocable and expirable.
- OAuth 2.1 supports public-client Dynamic Client Registration, Authorization
  Code with PKCE S256, explicit signed-in consent, and `job-tracker` scope.
  Access tokens are opaque, resource-bound, and expire after 10 minutes.
  Refresh tokens expire after 30 days, are single-use, and rotate on refresh;
  tokens may be revoked. PATs remain supported.
- Publish protected-resource and authorization-server metadata at the standard
  well-known URLs. Match registered redirect URIs exactly; permit HTTPS
  redirects or loopback HTTP callbacks. Client ID Metadata Documents and
  confidential clients are not supported.
- Bind tokens to the canonical MCP resource URL. Production derives it from
  `PHX_HOST` unless `MCP_RESOURCE_URL` overrides it. Development's default
  issuer is `http://localhost:$PORT/`, overridable with
  `MCP_OAUTH_ISSUER_URL`. Reject browser-origin DNS-rebinding attempts.

The web page at `/mcp-tokens` (navigation label **MCP**) lists the signed-in
user's PATs and OAuth connections. It creates PATs with one-time plaintext
display and confirmation-revokes either credential type. An OAuth connection
is one authorization/token family; revocation disables its access and refresh
tokens. Never expose plaintext again.

## Tool data contract

Every tool derives `%TrackMyJobEx.Accounts.Scope{}` from the authenticated
credential, re-fetches records through owner-scoped contexts, validates
association IDs, ignores client-supplied `user_id`, and treats another user's
IDs as not found.

The resume-list tool's `include_application_linked` flag defaults to `false`,
returning only resumes not linked to an application. `true` also includes
linked resumes; linking does not mean the content was tailored or forked.

The existing read-only `account_get` tool returns the authenticated user's ID
and effective email (User Config email when set, otherwise account email),
plus all shared User Config profile fields: full name, headline, phone,
location, LinkedIn, GitHub, and portfolio URLs. Unset fields are `null`;
print CSS is not profile information and is not returned.

Application tools accept, update, filter by, and return optional
`position_type` (`direct`, `agency`, `contract`, `freelance`). Responses include
an absolute HTTPS `application_url` generated from the configured public endpoint and
`/applications/:id`; callers cannot override its host.

Application create and update tools accept an optional `resume_id` to link a
resume owned by the caller. On update, omitting `resume_id` preserves the
current link; setting `clear_resume` to `true` removes the link. A resume ID
owned by another user is rejected. Application responses include `resume` as an
object containing the linked resume's `id` and `title`, or `null` when no resume
is linked. The application-resume relationship points to the live resume
record; it does not create a copy or snapshot.

Resume bodies, cover letters, and status-change notes are Markdown *source* in
both inputs and responses, never rendered HTML. Mark applicable schema fields
with `contentMediaType: "text/markdown"` where supported, and explicitly say
“Markdown source, not HTML” in field descriptions for clients that ignore
annotations. Sanitize any generated HTML used for web display.

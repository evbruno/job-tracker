# Authentication, Users, and Administration

Users authenticate with email and password. Public registration, password reset,
email confirmation, and email integration are not supported. Passwords are
securely hashed, email addresses are unique case-insensitively, and sessions use
the Phoenix authentication generator's standard expiry.

- Provision users with `mix users.create EMAIL` (optionally `--admin`); the task
  prompts for or accepts a password and fails clearly on invalid or duplicate
  input.
- Users can log in and out. A user flagged with a temporary password must enter
  their current credentials, then replace that password with matching new
  password and confirmation on the login page before receiving a session.
- Administrators may list, create, and delete users and manage MCP tokens for any
  user. They may set or clear the temporary-password flag but cannot delete
  their own account or demote themselves. Public registration stays disabled.
- The browser's IANA time zone is detected, validated server-side, and stored on
  the account. Application-list timestamps use that time zone and its applicable
  abbreviation; until a valid zone is stored, they display in UTC. Timestamps
  remain stored in UTC. An editable per-user time-zone setting is not provided.

Login rate limiting is not implemented by the application. See
[MCP access](mcp.md) for token authentication and
[ownership](../../PRODUCT.md#ownership-and-privacy) for data isolation.

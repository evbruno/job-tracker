# Tags

Tags categorize applications and resumes and are owned by a user. They have a
required, trimmed name of at most 50 characters and a creation timestamp.
Names are unique per user case-insensitively; preserve the original casing
for display and enforce uniqueness with a PostgreSQL `lower(name)` functional
index scoped by owner.

Users can select multiple existing tags on either resource and create tags
inline from application and resume forms. The standalone tag page supports
listing, renaming, and deleting tags. A tag created for one resource is
available for the other. Deleting a tag removes its joins from applications
and resumes without deleting either resource.

Submitted tag IDs must be validated as belonging to the current user before
association. Cross-user reads and mutations follow
[ownership rules](../../PRODUCT.md#ownership-and-privacy).

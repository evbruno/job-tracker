# Resumes and User Config

Each user can keep many independent resumes identified by title, without a
parent/version chain or default resume. The resume list shows only the user's
resumes, most recently updated first. It offers separate view and print icon
actions rather than whole-row navigation; no resume filters or pagination are
required.

## Resume fields and behavior

- Title (required, at most 255 characters); body (required Markdown source, at
  most 50,000 characters). Existing plain-text bodies remain readable.
- Email (required, at most 255 characters), prefilled from User Config when set
  and otherwise from the account. Users may edit it per resume.
- Optional full name and headline (at most 255 characters each), phone (at most
  50), location (at most 255), and LinkedIn, GitHub, and portfolio URLs.
- Shared user-owned tags; creation and last-updated timestamps.

Trim text; store blank optional text and URLs as `NULL`. Email must contain `@`
and cannot contain spaces, commas, or semicolons. URLs, when set, must be
absolute HTTP(S) URLs with a host and render through the safe URL helper.
Render Markdown as sanitized HTML; never trust raw HTML. Resume field or tag
edits update `updated_at`.

Users may create, edit, view, print, and confirmation-delete their own resumes.
Deletion hard-deletes resume-tag joins and unlinks applications, but does not
delete applications, their cover letters, or tags. Resumes share the
application tag vocabulary: select existing tags or create them inline with
comma-separated names, reusing names case-insensitively.

An authenticated standalone print view is available for any owned resume,
without an application link, application heading, or cover letter. It uses the
user's saved print CSS and the browser's Print / Save as PDF.

## User Config

Each user has an owner-scoped configuration of optional shared resume defaults:
email, full name, headline, phone, location, LinkedIn, GitHub, and portfolio
URLs. The resume form exposes the same shared fields; title and body belong
only to the resume. Validate optional email and HTTP(S) URLs as above. The
User Config page also displays the signed-in account email and current time
zone as read-only account information; an unset time zone is shown as UTC
(default).

Resume-list creation/update timestamps use the same user time zone and display
format as application-list timestamps, with UTC fallback.

New resumes prefill these fields from User Config but remain editable. **Save**
changes defaults only, leaving existing resumes untouched. **Save and Update
All Resumes** saves the configuration and applies shared values to *every
owned* resume in a single transaction. Blank optional values clear matching
resume fields. A blank configuration email falls back to the account email,
because resume email is required. Before bulk updating, explain overwrites
and blank-value clearing and require confirmation; Cancel changes nothing.

User Config also stores optional user-scoped CV print CSS (not a resume field).
It is limited to 10,000 bytes, rejects external resource loading including
`@import`, `url()`, and `image-set()`, and can be reset to the default. Blank
or invalid CSS must leave the default print layout readable. Print views work
in grayscale without depending on backgrounds.

File uploads/attachments, server-side PDF generation or storage, version
comparison, and default/primary resumes are out of scope.

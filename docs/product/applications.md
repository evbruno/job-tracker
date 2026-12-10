# Applications, Statuses, and Listing

An application is a user-owned job opportunity. Fields:

- Position/title (required, at most 255 characters); job description (at most
  20,000 characters); optional plain-text benefits/perks; optional Markdown
  cover letter; optional HTTP(S) job-posting URL.
- Company name (required plain text, at most 255 characters); optional recruiter
  name (plain text, at most 255 characters). Values are trimmed; blank recruiter
  is `NULL`. These are columns, not separate records. The form suggests distinct
  values from the user's earlier applications only; editing one application
  does not rename others.
- Optional whole-unit budget minimum and maximum, each non-negative and with
  minimum no greater than maximum; blank values are `NULL`.
- Optional start date (when the user applied or started the process); optional
  position fit (`Good`, `Moderate`, `Poor`); optional position type (`Direct`,
  `Agency`, `Contract`, `Freelance`).
- System-managed archived timestamp, current status, tags, creation timestamp,
  and last-updated timestamp.

Users can create, list, search, filter, view, edit, archive/unarchive, delete,
and change status. New applications start at `Interested` with an initial
history record. Archiving hides an application from the default list but keeps
its status history and tags; archived and all applications are available through
a filter. Archiving is reversible and needs no confirmation. Deletion requires
confirmation and hard-deletes history and application-tag joins, not the tags.
Field edits, status changes, and tag changes update `updated_at`.

## Status and history

Statuses are global, read-only records with a stable slug, display name, and
position, seeded by migration. The predefined statuses, in order, are:
Interested, Applied, Screening, Interview, Technical Interview, Final
Interview, Offer, Accepted, Declined, Rejected, Withdrawn, Failed, On Hold,
Ghosted, and Not Pursuing. `Not Pursuing` denotes an opportunity the user chose
not to apply to; it differs from declining an offer or withdrawing an active
application. Users may archive such opportunities.

Any status may transition to any *different* status. Reject a same-status
transition. The application stores its current status directly. Each
transition appends a history entry with previous status (nullable initially),
new status, timestamp, and optional notes (at most 2,000 characters). History
is oldest-first, append-only, and removed only when its application is deleted.
Status and history updates are atomic. Notes are Markdown source: display
sanitized rendered HTML, never trusted raw HTML.

## Listing and details

The list shows position, company, status, creation date, and, when set, position
fit and type. It searches position and company by case-insensitive partial
match. Filters include status, company, recruiter, fit, type, tags, and archive
state. Filters combine with AND, including multiple selected tags. Company and
recruiter filters use only the user's distinct existing values and match
case-insensitively. Filter and search state is bookmarkable in the URL.

Sort by start date, creation date, or last update, ascending or descending.
Default to latest start date first, with missing dates after dated applications.
Paginate at 25 per page. Show distinct empty states for no applications and no
matches. On narrow screens, rows show at most five tags and a “+N more”
indicator; details show all tags. The tag filter initially offers the five
most-used tags across the user's applications and lets the user show all tags.
Break usage ties and order remaining tags alphabetically.

Details show position, description, fit/type when set, job URL, company,
recruiter when set, current status, tags, linked resume and cover letter when
present, and complete history. Users can edit and change status there. Render
external links safely. Application-list creation timestamps display in the
user's detected time zone (UTC fallback).

## Application materials

An application can link to at most one of its owner's resumes; a resume can be
reused across applications. The link refers to the live resume record, not a
copy or snapshot. Validate ownership through scoped contexts. Deleting a
resume removes links but preserves applications and cover letters. Blank cover
letters are `NULL`; render Markdown with sanitized HTML.

The authenticated application-materials print page contains only the linked
resume and optional cover letter, without an application/company heading.
Printing uses the browser's Print / Save as PDF, not server-generated or stored
PDFs. Print styling controls margins, typography, page breaks, and hidden
navigation/actions; output must remain legible in grayscale.

---
name: seaglass-cli
description: Drive the user's Seaglass memory with the `seaglass` command-line tool instead of the Seaglass MCP tools. Use when the session context says the `seaglass` CLI is the transport, or when you have a shell but the Seaglass tools are not loaded. It maps each memory operation onto a command; the rules for when to read and write are in the seaglass-memory skill.
---

# The `seaglass` CLI: the same operations over a shell

The `seaglass` binary drives the same Seaglass backend as the MCP tools. It is
the path for this session when the session context says the CLI is the
transport; reach for it too when you have a shell and the MCP tools are not
loaded, when a scripted loop is cheaper than a tool call per item, or when a body
is large enough to want `--via-upload`. The core rules apply unchanged, and each
flag follows the rule written on the tool argument it spells; this skill only
maps those decisions onto commands. It is not a second set of rules.

Every command below takes `--json`; use it, and read the shapes described at
the end.

Contents: [the operation is the command](#on-this-path-the-operation-is-the-command),
[setup and auth](#setup-and-auth), [`seaglass session start`](#orientation-seaglass-session-start),
[read](#read-seaglass-search), [write a memory](#write-a-memory-seaglass-memory-store),
[write a document](#write-a-document-seaglass-document-store),
[attach an image](#attach-an-image-seaglass-image-attach),
[annotate](#annotate-seaglass-annotate),
[correct](#correct-seaglass-memory-update-and-seaglass-reconsolidate),
[pages](#pages-seaglass-page-), [style notes](#style-notes-seaglass-style-note-),
[feedback](#feedback-about-seaglass-itself),
[suggest a library, collections or sharing](#suggest-a-library-collections-or-sharing-seaglass-library-),
[the JSON](#reading-the-json), [exit codes](#exit-codes),
[never pass](#what-you-must-never-pass), [never author output](#you-never-author-command-output).

## On this path, the operation is the command

You are on this skill because the shell is the surface. The read and write
operations have MCP tool names (`search`, `store_memory`, `store_document`,
`update_memory`, `reconsolidate_memory`, `store_style_note`,
`update_style_note`), and on this path those names are not what you run. The
same decisions reach the same backend as `seaglass` command lines, so express
every one of them that way: run the command, or show the user the exact
command line you would run.

**Never narrate a call you cannot make.** Writing the operation's name in prose
-- `**search** (seaglass)`, `seaglass:search`, a `<tool_call>` block -- reads
like work and is not work: nothing runs, no result comes back, and the user is
left with a label instead of an answer. Asked what is known about a topic, the
read is `seaglass search "<topic>" --json`, run or offered. If you cannot run
it, say so and give the user the line to run.

| The decision the skill calls for | The command line it is here |
|---|---|
| Read: recall, "what do we know about X" | `seaglass search "X" --json` |
| Write a fact | `seaglass memory store --page ... --content "..." --json`, with `--library` when you can write to more than one library |
| Write a document | `seaglass document store ... --json`, with `--library` the same way |
| Attach an image from a file | `seaglass image attach memory_... --library "<library>" --file ./plan.png --description "..." --json` |
| Correct a fact with the right one | `seaglass search "X" --json`, then `seaglass memory store ... --supersedes memory_... --json` |
| Retract a fact nothing replaces | `seaglass memory update memory_... --action retract --note "..." --json` |
| Save a style note | `seaglass style-note store --scope page --page "X" --content "..." --json`; if it lists notes in force, save nothing when one already says it, else resend with `--supersedes snote_...` or `--beside` |

The skill decides *whether* an operation is called for and *what* goes in it;
this table only says what it looks like once it is. The rest of this skill
expands each row.

## Setup and auth

The CLI has its own credential, separate from the MCP connector's OAuth grant.
Two failure modes:

- **`seaglass: command not found`**: the CLI is not installed. Do that
  operation over the MCP tools, if they are loaded, and say so once. If the user
  wants the CLI, it installs with `curl -fsSL https://raw.githubusercontent.com/drummel/seaglass-alpha/main/cli/install.sh | bash`
  and then signs in (below); mention that once, when it matters, and do not retry
  in a loop.
- **Exit code 5 from any command, or `seaglass whoami` non-zero**: installed
  but not authenticated. When the Seaglass MCP tools are connected, call
  `cli_handoff` and run the `seaglass auth redeem <code>` command it returns:
  no browser, and nothing for the user to approve. Without the tools, reply
  with the offer at once, without first probing with `seaglass auth status` or
  `whoami` (the exit code already says what is wrong): offer to
  run `seaglass auth login` for the user rather than only describing it: say
  what it does and ask once, then run it on yes. It opens a browser and blocks
  until the user approves, so confirm before firing it. Either way the bearer
  token is cached at `~/.config/seaglass/token`, and every later `seaglass`
  call picks it up: rerun the command that failed, once. For a non-default
  deployment they `export SEAGLASS_URL=https://...` before logging in.

`SEAGLASS_TOKEN` exists as a CI / non-interactive fallback (the env var wins
over the cached file). Mention it only if the user asks about scripted or
headless auth, or when `auth redeem` prints that it is set: then the saved
token is shadowed until it is unset.

```bash
seaglass auth login              # opens a browser; ask the user first, then run on yes
seaglass auth redeem <code>      # no browser: the code comes from the cli_handoff tool
```

To verify the setup is live, run **one** of these, at most once per session:

```bash
seaglass auth status   # where the active token comes from + the URL
seaglass whoami        # round-trips an MCP initialize through the token
```

## Orientation: `seaglass session start`

```bash
seaglass session start --json
```

Starts the session: the user's profile (the same markdown as
`seaglass://profile`), their preferences and custom instructions, and any setup
step, as the `start_session` tool returns them. When the `SessionStart` hook
named the CLI as this session's transport, it already ran this, so re-run it
only for a fresh fetch. When the user asks that nothing from this chat be saved,
run it with `--off-the-record`: every later store in the chat is then refused,
until they ask you to save again and you run it with `--on-the-record`. `seaglass me` prints the profile alone. Neither is a gate
in front of a read: if the user's first message asks about a person, project or
topic, go straight to `seaglass search`.

## Read: `seaglass search`

This is the read. A question about a named person, project or topic is answered
by running this command and reading its JSON, not by naming `search` in prose
and not from memory.

```bash
seaglass search "<query>" --json
seaglass search "Ada Example" --type people --limit 5 --json
seaglass search "projects/project-example" --json      # typed slug: exact page
seaglass search "<query>" --no-body --json              # skeleton only: outline, no body
seaglass search "<query>" --account example-corp --json                    # one account you are connected to
seaglass search "<query>" --library example-corp/plans --after 2026-04-01T00:00:00Z --json   # one library, a time window
```

Every hit names its `account` (a handle and a display name) and its
`library`, in the form `--library` takes back.

Inspect the JSON `mode`:

- `page`: read `page.synthesis_markdown`; use `page.slug` for exact follow-up
  refs.
- `document`: full content in `document.content`.
- `memory`: one memory in `memory.content`.
- `index`: ranked results. Use the top hit when `suggested_action` is
  `use_top_candidate`; otherwise present options. A result with `kind`
  `memory` is a memory on no page, and one with `kind` `document` is a stored
  document: its `excerpt` quotes the passage that matched, and searching its
  `id` returns all of it.
- `resolution_required` (exit code 4): render
  `suggested_clarification_question` to the user and wait for their answer
  before retrying with the disambiguated `id` from `results`.
- `no_match` (exit code 3): nothing is on record. Answering the user, say so
  and do not fabricate; searching before a write, go on and run the write.

Fetched pages, documents and memories carry any attached annotations inline
under `annotations: [{id, content}]`.

## Write a memory: `seaglass memory store`

```bash
seaglass memory store --library "<library>" \
  --page "Ada Example" --type people \
  --content "Ada is leading the Q3 launch on Project Example." \
  --link-projects "Project Example" --link-topics "Q3 launch" \
  --capture-context "Came up while walking through the Project Example roadmap." \
  --json
```

- `--library` is the `library` argument: the library the write belongs in, by
  its slug from the map `seaglass session start` prints, or `handle/slug` when
  that map names libraries that way. Pick the library whose collections
  describe what you are writing; a new page is created there, and `--page` is
  looked up only there. When what you are writing could belong in more than
  one library or account on that map, ask the user which before you run the
  write (core rule 13). Leave it out only when you can write to a single
  library: with more than one, the write exits 2 and names them, and you ask
  the user which one before rerunning with `--library`.
- `--content` (or `--stdin`, or `--file`) is the `content` argument.
- `--source-kind` fills `source_origin`; it defaults to `conversation`, so
  pass it only for another origin (`paste` for text the user pasted).
- `--page` takes a name, a typed slug or a typed id. Pass it on nearly every
  write; with no `--page` the memory is stored unfiled. `--type` is required
  only when creating a new root page, and is the library's plural type slug
  (`people`, `projects`, `topics`, or whatever the library defines).
- `--title "..."` is the one-line `title`.
- The link flags mirror the `links` argument: `--link-people`,
  `--link-projects`, `--link-topics`, each repeatable. Other categories are
  not linkable by flag; name the page inline as `[[Canonical Name]]` in
  `--content` instead, which attaches the same way.
- `--capture-context "..."` is the `capture_context` argument.
- `--supersedes memory_01HX...` is the `supersedes` argument: one write that
  captures the correction and retires what it replaces.
- `--event-phrase "<the user's words>"` is the `event_phrase` argument: when it
  happened, as the user said it ("yesterday", "last week"). The server dates it;
  pass the words, not a date.
- `--event-time <ISO instant>` sets `event_time`, for an exact instant a source
  states. Pass one of the two, never both.

## Write a document: `seaglass document store`

```bash
seaglass document store --library "<library>" --file ./notes.md --page "<name>" --type projects --json
echo "<paste body>" | seaglass document store --library "<library>" --title "Q3 standup" --stdin --source-kind paste --page "Q3 launch" --type projects --json
seaglass document store --library "<library>" --file ./long-transcript.md --via-upload --page "Q3 standup" --type projects --json
```

`--file` reads the file itself, so where the CLI is signed in,
`seaglass document store --library "<library>" --file <path>` stores a file
without passing its contents through the chat. That makes it the cheap way to
store a README or other project file, even in a chat that otherwise writes
through the Seaglass tools.

`--via-upload` POSTs the body through the upload endpoint instead of the
JSON-RPC argument: same auth and provenance, cheaper for large bodies, and a
re-upload of the same body returns `{deduplicated: true}` with no new
extraction. It takes the same flags as the JSON-RPC path and needs `--file`.
`--no-extract` is `extract=false`. `--source-kind` defaults to a file upload; pass `paste` for
pasted text. `--file` auto-captures the
file's modification time as `--source-modified-at`; pass `--no-source-mtime`
to skip it, or `--source-authored-at` / `--source-modified-at` explicitly for
web pages and transcripts where the mtime means nothing.

## Attach an image: `seaglass image attach`

```bash
seaglass image attach memory_01HX... --library "<library>" --file ./floor-plan.png \
  --description "Floor plan of the ground floor, kitchen marked in red" --json
```

Puts an image file on one memory or one document you can read and may write. A
memory takes one image and a document several.
Where the CLI is signed in it is the way to attach a local file, even in a chat
that otherwise writes through the Seaglass tools. It takes only a file: an image at
a public URL goes to `attach_image`. When to attach an image, how to word its
description and which images to leave out are in the seaglass-memory skill's
"Attaching an image"; they hold here unchanged.

- `--description` is required and is the `description` argument: search and page
  placement use it alone, so make it good enough to place the image by.
- `--library` is the library the memory or document is in, as the search hit or
  the store's receipt named it. Leave it out only when its account has a single
  library; otherwise the command exits 2 and lists that account's.

When stderr says the image may or may not have been attached, rerun the same
command once. A memory or document you can read keeps one copy of an image: a
repeat adds nothing, leaves the first description as it is, and returns the image
already there with `deduplicated` true. Report that one as already attached, not as new.

## Annotate: `seaglass annotate`

```bash
seaglass annotate document_01HX... \
  "User clarified that this spec was the one Ada objected to in the budget discussion." \
  --library "<library>" --page "Project Example" --json
```

Attaches post-hoc context to an existing `document_*` or `memory_*`; the
annotation participates in synthesis like any other memory.

## Correct: `seaglass memory store --supersedes`, `memory update` and `reconsolidate`

A correction that gives the right fact is one write: search the subject first,
even when you hold the memory's id, then store the new fact with `--supersedes`
naming every stale id the search returned. Never retract and then store.

```bash
# Correct a fact: search the subject, then store the right one superseding the old
seaglass search "Ada Example" --json
seaglass memory store --library "<library>" --page "Ada Example" --content "Ada Example is the PM on Project Example." --supersedes memory_01HX... --json

# Retract a fact nothing replaces (the note is the tombstone label)
seaglass memory update memory_01HX... --action retract --note "wrong manager, user-confirmed" --json

# Diagnose memory confusion (analysis mode, no resolution)
seaglass reconsolidate "Ada Example" --json
# After the user confirms, apply one suggested resolution with the same query
seaglass reconsolidate "Ada Example" --kind split \
  --details-json '{"from_page_id": "page_01HX...", "new_pages": [{"title": "Ada Example (Example Corp)", "memory_ids": ["memory_01HX..."], "document_ids": []}]}' \
  --json
# One subject on several pages with one title: the same call offers their merge
seaglass reconsolidate "Project Example" --json
seaglass reconsolidate "Project Example" --kind merge \
  --details-json '{"from_page_ids": ["page_01HX...", "page_01HY..."], "keep_page_id": "page_01HX..."}' --json
```

`--resolution-json` takes one `suggested_resolutions` entry unchanged, in
place of `--kind` and `--details-json`.

The other `--action` values are `supersede` (with `--successor`) and
`redact`.

## Pages: `seaglass page ...`

```bash
# Who changed a page, and when
seaglass page history "Ada Example" --json
```

## Style notes: `seaglass style-note ...`

A style note says how pages are written; when one is called for, and what to
do with the notes in force, is the seaglass-memory skill's. A first
`style-note store` without `--supersedes` or `--beside`, where notes are
already in force there, saves nothing, lists them with their ids and exits
2; the refusal's `supersedes []` is `--beside`.

```bash
# One page, every page in a collection, or the whole library
seaglass style-note store --scope page --page "projects/project-example" --content "Put decisions in a table." --json
seaglass style-note store --library "<library>" --scope collection --collection projects --content "Lead with the status." --json

# Resend after the list: replace a note in it, or add beside them
seaglass style-note store --scope page --page "projects/project-example" --content "Put decisions in a table, newest first." --supersedes snote_01HX... --json
seaglass style-note store --scope page --page "projects/project-example" --content "Keep each section under ten lines." --beside --json

# A note's id on a page it applies to, then drop it with nothing in its place
seaglass search "projects/project-example" --with style_notes --json
seaglass style-note update snote_01HX... --action retract --reason "the user changed their mind" --json
```

A page note needs write on the page, and `--include-subpages` also reaches the
pages under it; a collection or library note needs manage on the library. The
`--with style_notes` field is left out of a page you may not edit.

## Suggest a library, collections or sharing: `seaglass library ...`

Once the user has agreed to a new library, or to a change to a library's
collections, one command saves the suggestion and prints the link where they
review, edit and save it. Give the user that link. Nothing is created or
changed until they save it there. Sharing works the same way: once they have
agreed to share something, `suggest-sharing` prints the link where they confirm
it, and nothing is shared before that.

```bash
# A new library the user agreed to
seaglass library suggest --name "House renovation" \
  --description "The kitchen and bathroom remodel: who does the work, what it costs and what was decided." \
  --collections-json '[{"name": "Contractors", "description": "One page per company working on the house."}, {"name": "Quotes", "description": "One page per quote received."}, {"name": "Decisions", "description": "One page per choice made, with why."}]' \
  --reason "Contractors and quotes keep coming up with nowhere to file them." --json

# Changes to a library's collections: add one, rename one, remove one
seaglass library suggest-changes --library house-renovation \
  --changes-json '[{"action": "add", "name": "Permits", "description": "One page per permit or inspection."}, {"action": "change", "collection": "contractors", "name": "Trades"}, {"action": "remove", "collection": "ideas"}]' \
  --reason "Permits have nowhere to go, and Ideas has not been added to in months." --json

# Sharing: exactly one of --page, --collection or --whole-library
seaglass library suggest-sharing --audience public --page "projects/project-example" \
  --reason "You asked to put the project page on the web." --json
seaglass library suggest-sharing --audience people --page "projects/project-example" \
  --emails ada@example.com --emails bo@example.com \
  --reason "You asked to send the project page to Ada and Bo." --json
```

## Feedback about Seaglass itself

```bash
seaglass send-product-feedback --kind bug --body "The search result had no outline block." --json
```

The source-connector operations have no CLI command by design; they are
MCP-only.

## Reading the JSON

`seaglass search --json` returns one of:

```json
{"mode": "page",     "page":     {"id": "page_01...", "slug": "people/ada-example", "title": "Ada Example", "synthesis_markdown": "..."}}
{"mode": "document", "document": {"id": "document_01...", "title": "...", "content": "..."}}
{"mode": "memory",   "memory":   {"id": "memory_01...", "content": "...", "primary_page_id": "page_01..."}}
{"mode": "index",    "results":  [{"id": "page_01...", "kind": "page", "title": "...", "excerpt": "...", "match_score": 0.033}, {"id": "memory_01...", "kind": "memory", "title": "...", "excerpt": "...", "match_score": 0.016}, {"id": "document_01...", "kind": "document", "title": "...", "excerpt": "...", "match_score": 0.016}], "suggested_action": "use_top_candidate"}
{"mode": "resolution_required", "results": [...], "suggested_clarification_question": "Did you mean Ada Example (Example Corp PM) or Ada Example (the founder)?"}
{"mode": "no_match", "results": []}
```

`seaglass memory store --json` returns:

```json
{"success": true, "memory_id": "memory_01...", "primary_page_id": "page_01...",
 "resolved_refs": [...], "created_pages": [...], "receipt": {...}}
```

A non-zero exit from `memory store` / `document store`, or a response without
`success: true`, means the fact is NOT in Seaglass, and you report it the way
the core rules say to report a write that did not land. Every state-changing
response carries the same `receipt` the tools return.

`seaglass reconsolidate` in analysis mode returns `mode: analysis`,
`diagnosis`, `sub_identities`, `suggested_resolutions` and a
`suggested_clarification_question` to ask the user before the apply call.

## Exit codes

| code | meaning | action |
|---|---|---|
| 0 | success | continue |
| 1 | generic failure (a changed command will not fix it) | read stderr; an HTTP 5xx is retried once (core rule 8), nothing else is |
| 2 | usage error: the command line is wrong (a flag missing, unknown, or with a bad value; a `--type` to add; a heading the page lacks; a `--library` to name, or one you cannot use), and stderr names the fix | fix the command as stderr says (`seaglass <cmd> --help`), rerun once |
| 3 | not found (`search` returned `no_match`, or a named page or resource does not exist) | answering the user, tell them honestly and do not fabricate; searching before a write, run the write; a write that exits 3 failed, so say so first |
| 4 | resolution required (ambiguous page reference) | ask the user the clarification question shown in stderr / `--json` data |
| 5 | auth failure (token missing, revoked, or invalid) | With the Seaglass MCP tools connected: call the cli_handoff tool, then run `seaglass auth redeem <code>` with the code it returns. Without them: run `seaglass auth login`, which opens a browser for the user to approve. Then rerun the failed command once. Never loop. |

A host denial with no exit code is core rule 11.

## What you MUST NEVER pass

- `--user-id`, `--agent-id`, `--session-id`, or any identity flag. They do not
  exist; auth comes from the cached token (or `SEAGLASS_TOKEN` in CI), never
  from a flag.
- `seaglass search` output piped back into `seaglass memory store`: you would
  re-store what you just retrieved.

## You never author command output

A command has run only when you ran it and received its output. If you cannot
run commands here, propose the command and stop; let the user run it and paste
the result back. Never write out a result you did not receive, not as an
illustration and not in a transcript-shaped block.

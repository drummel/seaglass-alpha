# `seaglass` — Seaglass CLI

Thin command-line client for the Seaglass memory layer, written in Go. It talks
to the same `/mcp` JSON-RPC endpoint that Claude Code, Claude Desktop, Cursor
and OpenClaw use, so the auth / session / tool surfaces are identical to the MCP
plugin.

This exists for two reasons:

1. **Developer velocity.** Capture, replay, and audit memories without spinning
   up an MCP client.
2. **Token-cheap agent integration.** The [`seaglass`](../plugin/plugins/seaglass)
   plugin's skill carries a CLI reference that teaches Claude Code (or any
   shell-capable agent) to drive Seaglass over `bash` instead of MCP, and its
   session hooks shell out to this binary.

The CLI is a single static binary (CGO disabled), so it has no runtime
dependency, a sub-10ms cold start, and one Linux build runs on both glibc and
musl (Alpine).

## Install

```bash
# One-line installer (detects OS/arch, verifies checksum, installs to ~/.local/bin):
curl -fsSL https://raw.githubusercontent.com/drummel/seaglass-alpha/main/cli/install.sh | bash

# Or download a binary from the GitHub Releases page and put it on your PATH:
#   https://github.com/drummel/seaglass-alpha/releases
```

Pin a version with `SEAGLASS_VERSION=1.2.3`, or an install dir with
`SEAGLASS_INSTALL_DIR=…`. After install, `seaglass --version` prints the version.

## Configure

```bash
# Browser-link auth: opens the admin UI, you click Approve, token is cached.
# Pass --url to log in to a specific server and pin it for later commands.
seaglass auth login --url https://your-seaglass.example.com

# No browser (an agent with the Seaglass MCP tools): the cli_handoff tool
# returns a single-use code.
seaglass auth redeem <code>
```

The token is written to `~/.config/seaglass/token` and the URL pin to
`~/.config/seaglass/config.json`. The server URL resolves through three layers,
most-specific first: `SEAGLASS_URL` (env) > the `auth login --url` pin > the
baked default (the hosted server in a published build; `http://localhost:8008`
in-repo). For CI, inject a token via `SEAGLASS_TOKEN`; while it is set it
overrides the saved token, and `auth login` / `auth redeem` say so.

Run `seaglass --help`, or `seaglass <cmd> --help`, for the full surface
(each command's help marks its required flags and lists every flag's allowed
values and default):
`auth`, `search`, `memory`, `document`, `annotate`, `page`, `library`,
`style-note`, `profile`, `session`, `reconsolidate`, `install`, `bridge`, `whoami`, `tools`,
`update`, `me`, and `send-product-feedback`.
`image` attaches an image file, as described below.
`seaglass session start` is the first call of a session: it calls the server's
`start_session` tool and prints the profile and any setup step (the plugin's
`SessionStart` hook runs it when the CLI is signed in).

`seaglass library suggest` and `seaglass library suggest-changes` wrap the
`suggest_library` and `suggest_collection_changes` tools: each saves a suggestion
and prints the link where the user reviews, edits and saves it, and creates or
changes nothing itself. Their lists are JSON (`--collections-json`,
`--changes-json`), because each entry is an object. Against a server that does
not list those tools, the command exits 1 and says nothing was saved.

`seaglass library suggest-sharing` wraps `suggest_sharing` the same way:
it saves a suggestion to share exactly one of a page (`--page`), a
collection (`--collection`) or the whole library (`--whole-library`), and prints
the link where the user confirms it. Nothing is shared and no one is emailed
until they do. `--audience public` puts it on the web for anyone; `--audience
people` takes a page and `--emails`, repeated once per address, up to 10.

`seaglass style-note store` and `seaglass style-note update` wrap the
`store_style_note` and `update_style_note` tools: a style note says how pages
are written, at one page (`--scope page --page`), a collection
(`--scope collection --collection`) or a whole library (`--scope library`),
and is in force once saved. Where notes are already in force there, a
`store` without `--supersedes` or `--beside` saves nothing, lists them with
their ids and exits 2: save nothing if one already says it, or resend with
`--supersedes <id>` to replace one, or `--beside` (an empty `supersedes`) to
add the note beside them. `seaglass search <page> --with
style_notes` lists the notes in force on a page you may edit, with the id
`update` takes; `update --action retract` drops one with nothing in its place,
as `seaglass memory update --action retract` drops a memory.

`seaglass image attach` puts an image file on a memory or a document:

```bash
seaglass image attach memory_01HX... --library example-corp/plans --file ./floor-plan.png \
  --description "Floor plan of the ground floor, kitchen marked in red"
```

The description is required and is all Seaglass reads of the image: search and
page placement use it alone, so say what the image shows, any text in it
included. The image is a still PNG, JPEG or WebP, and an outside service checks
it before it is kept. A memory takes one image, so store a memory for each; a
document takes several. `--library` is the library the memory or document is in;
leave it out only when its account has a single library. The command attaches
only to a memory or document you can read, and there a repeat adds no second
copy, so a run whose outcome is unknown is safe to repeat.

## Exit codes

| code | meaning | what to do |
|---|---|---|
| 0 | success | continue |
| 1 | generic failure (a changed command will not fix it) | read stderr; investigate |
| 2 | usage error: the command line is wrong (a flag missing, unknown, or with a bad value; a `--type` to add; a heading the page lacks; a `--library` to name, or one you cannot use), and stderr names the fix | fix the command as stderr says (`seaglass <cmd> --help`), rerun once |
| 3 | not found (`search` returned `no_match`, or a named page or resource does not exist) | answering the user, tell them honestly; searching before a write, run the write; a write that exits 3 failed |
| 4 | resolution required (ambiguous page reference) | ask the user the clarification question |
| 5 | auth failure (token missing, revoked, or invalid) | With the Seaglass MCP tools connected: call the cli_handoff tool, then run `seaglass auth redeem <code>` with the code it returns. Without them: run `seaglass auth login`, which opens a browser for the user to approve. Then rerun the failed command once. A set `SEAGLASS_TOKEN` overrides the saved token. |

## How it works

`seaglass` POSTs JSON-RPC payloads to `${SEAGLASS_URL}/mcp` with the cached
bearer token. Most subcommands wrap a single MCP tool call; `auth`, `install`,
`update` and `session end` speak to REST endpoints, and `session start` calls
the `start_session` tool. `me` (and `profile --render`) read the
`seaglass://profile` resource; `profile` and `profile agents` read your profile
and the agents connected to your account over REST. Profile *writes*, and each
agent's own settings, live only in the web app.

A write names its library with `--library`: its slug, or `handle/slug` when
your libraries span more than one account (e.g. `example-corp/plans`). Leave it
out only when you can write to a single library; with more than one, the write
exits 2 and names them. `search` takes `--library` and `--account` (a handle) to
narrow a read that otherwise spans every account you are connected to.

`seaglass bridge` (aliased `seaglass mcp`) is a stdio MCP transport bridge —
JSON-RPC frames on stdin, responses on stdout — pointed at the same `/mcp`
endpoint with the same cached token, so `.mcp.json` and Claude Desktop configs
inherit `seaglass auth login`'s token without an env var.

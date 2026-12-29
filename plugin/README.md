# Seaglass Memory Plugin

Connects Claude to the Seaglass personal memory layer. Once installed, Claude automatically captures and recalls context about people, projects, and topics across conversations.

One plugin, `seaglass`, does the whole job. It bundles:

- **The remote memory connector** — the plugin declares Seaglass's hosted MCP endpoint (`<server>/mcp`), and the host runs its own browser sign-in for it (the Claude chat apps add the connector separately, see [below](#install-in-claude-desktop-and-claudeai)). No local process, no token to copy. This is the full agent-facing tool surface: starting a session (`start_session`, the first call of every session, which returns the user's profile, preferences and any setup step), reading (`search`), writing (`store_memory`, `store_document`), retiring and redacting (`update_memory`), reconsolidating (`reconsolidate_memory`), reading a page's edit history (`get_page_history`),
  and, while the server's transcript capture is on (it is off for now), tracing back through past sessions (`search_sessions`, `read_session`).
- **The guide skill** (`guide`) — teaches Claude when and how to read and write memories from conversation signals,
  how to correct what memory holds, and how to handle private content.
- **The CLI skill** (`cli`): it maps the same operations onto the `seaglass` CLI for shell-capable clients (the token-cheap path; see [Tools / commands](#tools--commands)). It loads when the session's transport is the CLI, or when the agent has a shell and no Seaglass tools.
- **Three commands** you type: `/seaglass:status` reports whether this client is actually connected to Seaglass and, if not, the one step that connects it; `/seaglass:search <text>` looks something up; `/seaglass:store <text>` saves the text after it. (`/seaglass:recall` and `/seaglass:checkpoint` are deprecated: use `search` and `store`.)
- **Session lifecycle hooks** (Claude Code, and any host that runs command hooks) — `SessionStart` states before the first turn whether the CLI or the tools are this session's transport: on the tools it tells the agent to call `start_session` first, and with a signed-in CLI it runs `seaglass session start` and injects what it prints (the profile, the resume briefing, a first chat's welcome and any setup step); `SessionEnd` closes the `sessions` row server-side. Hosts that ignore hooks still get the skills and the connector; `/seaglass:status` starts the session there on request.

The hooks shell out to the `seaglass` CLI, so the CLI is the plugin's second, optional prerequisite: without it the connector still works and the profile and resume briefing still arrive over MCP through `start_session`, but there is no automatic profile injection, and no transcript capture when the server turns it on.

**Just want the connector?** You do not need the plugin at all. Add your Seaglass server's connector URL (`<server>/mcp`) as a custom connector in claude.ai, Claude Desktop, Cursor, or Claude Code, approve in the browser, and `search` works. The Add an agent page in the Seaglass web app (Your agents, then Add) has one-click buttons and copyable recipes for every client.

A second plugin, `plugin/plugins/seaglass-hermes/`, is for the [Hermes](https://github.com/NousResearch/hermes-agent) agent. Hermes does not read Claude marketplaces, so `marketplace.json` lists only `seaglass`; Hermes installs the folder directly with `hermes plugins install drummel/seaglass-alpha/plugin/plugins/seaglass-hermes --enable`. Its README has the full setup.

## Prerequisites

The connector needs nothing installed. For the hooks and the CLI path:

1. **Install the `seaglass` CLI** (one-time):

   ```bash
   curl -fsSL https://raw.githubusercontent.com/drummel/seaglass-alpha/main/cli/install.sh | bash   # installs the prebuilt binary
   ```

2. **Authenticate the CLI**:

   ```bash
   seaglass auth login
   ```

   This opens the Seaglass admin UI in your browser, asks you to approve the connection, and stores a bearer token at `~/.config/seaglass/token`. The hooks and every `seaglass` command pick it up from there. This is a separate credential from the connector's browser sign-in: the connector authorizes the host, the CLI token authorizes the binary.

   For a non-default deployment, set `SEAGLASS_URL` before logging in:

   ```bash
   export SEAGLASS_URL="https://your-seaglass-instance.example.com"
   seaglass auth login
   ```

## Install in Claude Code

```bash
# 1. Add the marketplace
/plugin marketplace add drummel/seaglass-alpha

# 2. Install the plugin (connector + skills + hooks)
/plugin install seaglass@seaglass-memory-stg

# 3. Authorize the connector
/mcp            # pick plugin:seaglass:seaglass-stg, choose Authenticate, approve in the browser
```

That's it. The connector is authorized once per machine and the tools load on the next turn; the hooks use whatever token `seaglass auth login` cached. Rotate the CLI token by re-running `seaglass auth login`; no client config change needed.

### Local development install

If you're working from a local clone instead of the GitHub repo:

```bash
/plugin marketplace add /path/to/seaglass
/plugin install seaglass@seaglass-memory-stg
```

An unpublished checkout still holds the `https://api-stg.seaglassai.com` placeholder in `.mcp.json`, so its connector points nowhere. Against a dev API, add the connector by hand instead:

```bash
claude mcp add --transport http seaglass http://localhost:8008/mcp
# or the stdio bridge, which follows SEAGLASS_URL and the cached CLI token:
claude mcp add --transport stdio seaglass -- seaglass bridge
```

### Upgrading from the `seaglass-cli` plugin

The marketplace used to ship a second plugin, `seaglass-cli`, that taught the CLI path on its own. That teaching now lives inside `seaglass`, as its `cli` skill, so one install covers both. If you installed it:

```bash
claude plugin uninstall seaglass-cli@seaglass-memory
/plugin install seaglass@seaglass-memory-stg
```

Older installs under the pre-rename names (`seaglass-memory@seaglass-memory-plugin`, `seaglass-memory-cli@seaglass-memory-plugin`) uninstall the same way.

### Uninstall

```bash
claude plugin uninstall seaglass@seaglass-memory-stg
```

## Install in Claude Desktop and claude.ai

### Plugin (recommended on paid plans)

Open **Customize**, then **Plugins**, click **+** under Personal plugins, choose **Add marketplace** and enter the marketplace's GitHub repository (`drummel/seaglass-alpha`), then install `seaglass`. Adding the plugin does not add its connector to your Claude account: on the plugin's page, click **Connect** (in the header, or on the Seaglass row under **Connectors**) and approve in the browser. If you don't see it, connect Seaglass under **Customize**, then **Connectors**, or, if it isn't listed there, open https://get-stg.seaglassai.com/claude, which opens the add-connector dialog with Seaglass filled in. Skills load on the web and in the Desktop Chat tab; neither runs command hooks, so run the `status` command there to start the session yourself.

### Remote connector (no plugin)

Add your Seaglass server as a custom connector: **Customize**, **Connectors**, **Add custom connector**, paste `<server>/mcp`, and approve in the browser. https://get-stg.seaglassai.com/claude opens this dialog with Seaglass filled in. A connector added once reaches claude.ai, Desktop and mobile. No CLI, no local process. (The old one-click `.mcpb` bundle has been removed; the connector replaces it.)

### Manual JSON config (stdio fallback)

Use this only if you specifically need a local stdio server — for example local development against a dev API, or a host without remote-connector support. `seaglass bridge` is dev tooling, not the primary install path.

Claude Desktop uses a JSON config file to register MCP servers. Open your config file:

- **macOS:** `~/Library/Application Support/Claude/claude_desktop_config.json`
- **Windows:** `%APPDATA%\Claude\claude_desktop_config.json`

Add the `seaglass` entry under `mcpServers`:

```json
{
  "mcpServers": {
    "seaglass": {
      "command": "seaglass",
      "args": ["bridge"]
    }
  }
}
```

`seaglass bridge` is a local transport adapter (stdio MCP ↔ HTTP MCP) that proxies frames to the Seaglass API using the token cached by `seaglass auth login`. No URL or token lives in this config — change either with `seaglass auth login` (or `export SEAGLASS_URL=…` before launching Claude Desktop) and the server picks them up on next restart. `seaglass mcp` still works as a backward-compatible alias.

Restart Claude Desktop to pick up the change. To uninstall, remove the `seaglass` entry from `mcpServers` and restart.

## Install in ChatGPT / Codex

The same plugin installs on ChatGPT/Codex from its plugin surface. One repo ships both manifests: Codex reads `.codex-plugin/plugin.json`, Claude reads `.claude-plugin/plugin.json`, and both share the `skills/` and `hooks/` directories. Both manifests declare the same remote connector (`.codex-plugin/mcp.json` and `.mcp.json` are kept equal by a test).

> Hook-config validation is docs-grade and should be confirmed against the live [Codex hooks docs](https://developers.openai.com/codex/hooks) at install time.

1. `codex plugin marketplace add drummel/seaglass-alpha`, then `codex plugin add seaglass@seaglass-memory-stg` (Codex 0.131.0 or later).
2. **Trust the hooks.** Installing a plugin does not trust its executable hooks. Open `/hooks`, review the Seaglass session hooks, and trust them, otherwise they stay skipped.
3. **Authenticate the connector** the first time a memory tool is used: run `codex mcp login seaglass-stg` (or click Authenticate) and approve in the browser. The token is managed by Codex; no token lives in any config file.

Hooks fire on Codex's `SessionStart`, `SessionEnd`, `Stop`, and `PreCompact` — both manifests point at the same `hooks/hooks.json`, which declares all four. A session that dies without its `SessionEnd` hook running stays open on the server; nothing closes a session for being idle. Install the CLI (`curl -fsSL https://raw.githubusercontent.com/drummel/seaglass-alpha/main/cli/install.sh | bash`) and authenticate it (`seaglass auth login`) for the hooks and the shell path, exactly as on Claude Code.

### Degraded mode

If the connector is unauthenticated, the skill tells the agent which sign-in to name. If the CLI is missing or unauthenticated, the session hooks degrade to a one-line nudge and never block the session, on every host.

## Install in Cursor

The same plugin installs in Cursor (2.5 or later). Cursor reads `.cursor-plugin/plugin.json`, which points at the same `skills/`, the same connector (`.mcp.json`), an always-on rule (`rules/seaglass.mdc`) that opens every chat with `start_session`, and a Cursor-format hooks file (`hooks/cursor-hooks.json`) that runs the same session scripts.

Until Seaglass is listed in Cursor's own marketplace, install it one of two ways:

- **As a team marketplace** (Cursor Teams and Enterprise). A Cursor admin opens the dashboard, Settings, Plugins, and under Team Marketplaces chooses **Import**, pastes `https://github.com/drummel/seaglass-alpha`, and turns on the `seaglass` plugin. Members then install it from Customize, or with `/add-plugin seaglass` in the chat box.
- **Locally**, on one machine:

  ```bash
  git clone --depth 1 https://github.com/drummel/seaglass-alpha /tmp/seaglass-plugin
  mkdir -p ~/.cursor/plugins/local
  rm -rf ~/.cursor/plugins/local/seaglass
  cp -R /tmp/seaglass-plugin/plugin/plugins/seaglass ~/.cursor/plugins/local/seaglass
  ```

  Then run **Developer: Reload Window**.

Then connect: open Cursor Settings, Tools & MCP, and click **Connect** next to `seaglass`. Approve Seaglass in the browser, then start a new chat, because the chat you have open cannot see the tools yet.

The plugin registers its own `seaglass` server. If you already added Seaglass with the web app's **Add to Cursor** button, remove one of the two entries in Tools & MCP, or the agent sees every tool twice.

Cursor runs `sessionStart` and `sessionEnd` through `bash`, so the hooks need a `bash` on `PATH` (Windows without one skips them; the rule and the connector still work). Transcript capture is not wired up for Cursor yet.

## Install in Grok Build

> Not yet checked in a live `grok`.

The same plugin installs in Grok Build (2.0.9 or later). Grok reads `.grok-plugin/plugin.json`, which points at the same `skills/`, the same connector (`.mcp.json`), and a hooks file of its own (`hooks/grok-hooks.json`) that runs the same session scripts.

```bash
grok plugin marketplace add https://github.com/drummel/seaglass-alpha
grok plugin install seaglass
```

Then sign in: in `grok`, open `/mcps`, select `seaglass-stg` and authenticate, or run `grok mcp login seaglass-stg`, and approve Seaglass in the browser. Start a new chat so the agent sees the tools.

Grok runs the session hooks through `bash`, so they need a `bash` on `PATH`. Transcript capture is not wired up for Grok Build.

## Verifying the connection

Once installed, ask Claude:

> What do you know about me?

If the connection is working, Claude will read from your Seaglass instance. `/seaglass:status` gives the same answer in one line. If it fails, re-authorize the connector in the host (`/mcp` in Claude Code; Customize, Connectors elsewhere). For the CLI side:

```bash
seaglass auth status   # show where the active token comes from + which URL
seaglass whoami        # round-trip an MCP initialize through the cached token
```

If `seaglass whoami` works but the hooks report the CLI missing, the most common cause is that the GUI client launched before `seaglass` was on PATH — restart the client.

## Automation / CI

For CI and other non-interactive contexts where `seaglass auth login` isn't viable, run `seaglass auth login` once on a machine with a browser and inject the token it saves (`~/.config/seaglass/token`) into the runner as `SEAGLASS_TOKEN`. A device-link token does not expire and no web page revokes one yet, so treat it as a long-lived secret. The env var still wins over the cached file, so a CI runner exporting it gets the same behavior as an interactive shell that ran `seaglass auth login`. An agent that already has the MCP tools but no CLI token can call `cli_handoff` and redeem the code it returns with `seaglass auth redeem <code>`, no browser needed.

## Tools / commands

The connector and the CLI drive the same backend over the same operations. The connector surfaces them as JSON-RPC tools; the CLI surfaces them as `seaglass` subcommands, taught by the `cli` skill. The agent-facing surface is the same set either way:

| MCP tool | CLI command | What |
|---|---|---|
| `start_session` | `seaglass session start` | Start a session: the profile, the preferences and any setup step |
| `search` | `seaglass search` | Read — recall synthesized knowledge |
| `store_memory` | `seaglass memory store` | Write a memory |
| `store_document` | `seaglass document store` | Write a document |
| `update_memory` | `seaglass memory update` | Retract / supersede / redact a memory or document |
| `reconsolidate_memory` | `seaglass reconsolidate` | Diagnose + resolve memory confusion |
| `get_page_history` | `seaglass page history` | Read a page's edit history |
| `send_seaglass_product_feedback` | `seaglass send-product-feedback` | Send feedback about Seaglass itself |

**MCP/agent-only — no CLI command, by design:** the transcript-recall tools
(`search_sessions`, `read_session`) and the source-connector tools
(`list_source_connections`, `list_available_documents`, `import_source_document`,
`resync_source_document`). The transcript-recall tools are listed only while the
server's transcript capture is on, and it is off for now.
Connecting a source and curating its available
documents happen on the web; the agent imports from that shelf.

### Nested wiki sub-pages

Every operation that accepts a page reference also accepts a **typed
slug** like `projects/seaglass/competitors` or
`projects/seaglass/data-model/schema`. Slugs are lowercase kebab-case;
the first segment is the page type (`people` / `projects` / `topics` are
the seeded suggestions, but each library defines its own)
and is inherited by every descendant — within `projects/seaglass`, every
sub-page is part of that project.

**Parents must already exist.** Creating `projects/seaglass/competitors`
requires `projects/seaglass` to already be a page; Seaglass never
auto-creates ancestors. Reach for a sub-page when a page outgrows
itself: create the parent first, then add the child with a
`store_memory` / `store_document` whose `primary_page` is a slug
pointing at the new sub-page.

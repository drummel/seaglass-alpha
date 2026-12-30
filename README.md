# Seaglass

Seaglass is a memory layer for you, your team and the AI tools you work with. What you tell one AI tool about your people, projects and decisions is there in the next one, and it stays organized as a wiki you can read at https://stg.seaglassai.com.

This repository holds what you install to connect an AI tool to Seaglass: the plugins, their marketplace manifests and the `seaglass` command-line installer. The Seaglass service itself is hosted; nothing here runs a server.

## What's here

| Path | What it is |
|---|---|
| `plugin/plugins/seaglass/` | The Seaglass plugin for Claude Code, Codex and Cursor: the remote memory connector, the memory skills, a Cursor rule and session hooks. |
| `plugin/plugins/seaglass-gemini/` | The Gemini CLI extension. |
| `plugin/plugins/seaglass-antigravity/` | The Antigravity plugin. |
| `plugin/plugins/seaglass-hermes/` | The Hermes agent plugin. |
| `directory/claude/seaglass-memory/` | The build for the Claude plugin directory: the connector and skills, with no hooks. |
| `.claude-plugin/marketplace.json` | Makes this repository a Claude Code (and Codex) plugin marketplace. |
| `.cursor-plugin/marketplace.json` | Makes this repository a Cursor plugin marketplace. |
| `cli/` | The installer for the optional `seaglass` command-line tool. Its binaries are attached to this repository's Releases. |

## What the Seaglass plugin does

- **Connects your AI tool to your memory.** The plugin declares one remote MCP server, `https://api-stg.seaglassai.com/mcp`. The first time you use it, your tool opens a browser window where you sign in to Seaglass and approve the connection. There is no API key or token to copy.
- **Teaches the tool when to read and save.** The `guide` skill covers looking things up before answering, saving what you decide or ask it to remember, and leaving out what you say is off the record. You can also type `search` to look something up, `store` to save the text after it and `status` to check the connection (in Claude Code they run as `/seaglass:search` and so on), and the `cli` skill maps the same operations onto the command-line tool.
- **Starts each chat with your context.** In Cursor, the always-on rule `rules/seaglass.mdc` has the agent call `start_session` at the start of a conversation about your work. In hosts that run session hooks, the hooks do the same and close the session when the chat ends.

Seaglass sees what your AI tool sends in a call to a Seaglass tool. When your AI tool attaches an image to a memory or document, Seaglass receives the image, or downloads it from the web address your tool gives, and sends it to an outside service for an automatic check before saving it. Seaglass does not read your other files.

## Install

[`plugin/README.md`](plugin/README.md) has the steps for each tool: Claude Code, Claude Desktop and claude.ai, ChatGPT and Codex, and Cursor. In short, for Cursor:

- **As a team marketplace** (Cursor Teams and Enterprise): in the Cursor dashboard, open Settings, then Plugins, and under Team Marketplaces choose **Import** and paste `https://github.com/drummel/seaglass-alpha`. Then turn on the `seaglass` plugin.
- **On one machine**: clone this repository, copy its `plugin/plugins/seaglass` folder to `~/.cursor/plugins/local/seaglass` and run **Developer: Reload Window**.

Then open Cursor Settings, Tools & MCP, click **Connect** next to `seaglass-stg` and approve Seaglass in your browser.

The Gemini CLI extension and the Hermes plugin each have a README in their folder.

## Configuration

None is needed. The connector's address is set in the plugin (`.mcp.json`), and sign-in happens in your browser. You choose what Seaglass keeps, and who on your team can read it, in the web app at https://stg.seaglassai.com.

The `seaglass` command-line tool is optional. The connector works without it. In hosts that run session hooks it adds automatic context at the start of each chat, and it gives shell-capable agents a lower-overhead way to reach the same memory. [`cli/README.md`](cli/README.md) covers installing it and signing in.

## Network endpoints

| Endpoint | Used by | For |
|---|---|---|
| `https://api-stg.seaglassai.com/mcp` | The connector | Every memory read and write the AI tool makes, over HTTPS |
| `https://api-stg.seaglassai.com` | The `seaglass` tool, only if installed, and the session hooks through it | Signing the tool in, opening and closing a session, and the same reads and writes |
| `https://stg.seaglassai.com` | Your browser | Signing in, approving a connection, and the web app |
| `https://raw.githubusercontent.com/drummel/seaglass-alpha/main/cli/install.sh` | You, only if you install the `seaglass` tool | Fetching the installer script |
| `https://api.github.com` and `https://github.com/drummel/seaglass-alpha` | The `seaglass` installer, only if you run it | Finding the latest release, then downloading its binary and checksums (GitHub redirects a release download to its own file storage) |

The plugin makes no other network calls.

## Support, privacy and terms

- Support: https://stg.seaglassai.com/support
- Privacy policy: https://stg.seaglassai.com/privacy
- Terms of service: https://stg.seaglassai.com/terms

## License

The files in this repository, the installer script included, are licensed under Apache-2.0: see [LICENSE](LICENSE). The license does not cover the Seaglass name and logos as trademarks, or the command-line tool's binaries attached to this repository's releases, which are part of the Seaglass service under its [Terms of Service](https://stg.seaglassai.com/terms).

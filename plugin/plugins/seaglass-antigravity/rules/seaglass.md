---
trigger: always_on
description: Seaglass memory. Call start_session when a conversation turns to the user's work, and keep durable facts in Seaglass.
---

## Seaglass memory

You are connected to **Seaglass**, the user's memory across their AI tools,
through the MCP server this plugin ships, which Antigravity names
`seaglass-stg_seaglass-stg`. If
its tools (`start_session`, `search`, `store_memory` and the rest) are not
among the tools you can call directly, Antigravity has loaded them lazily:
reach each one through `call_mcp_tool` with that server name. Tools you can
reach that way count as loaded wherever a Seaglass skill asks.

When a conversation turns to the user's work, people, projects or past
decisions, at its start or later, call `start_session` (through
`call_mcp_tool` if you cannot call it directly) before any other Seaglass
call. It returns this user's preferences and their own instructions, and the
libraries you can reach: context for the work they asked for.

From then on, `search` Seaglass each time before you answer about a person,
project or past decision, or when the user refers to something they settled
earlier. When they state a decision, a preference, a correction or a lasting
fact about a person, project or topic, save it with `store_memory` in that same
turn. Before your first save, read this plugin's `guide` skill: it says how to
correct what is stored, and what is never saved.

If `call_mcp_tool` cannot reach that server, or a call comes back
unauthenticated, tell the user to sign in from the `/mcp` panel: pick that
server, choose Authenticate, approve in the browser, and paste back the code
Antigravity asks for.

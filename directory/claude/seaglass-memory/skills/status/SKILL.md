---
name: status
description: Report whether this client is actually connected to Seaglass, and what to run if it isn't. Use when the user types /status, asks "is Seaglass working", "am I connected", or "why isn't Seaglass saving anything".
disable-model-invocation: true
---

# Seaglass connection status

1. **Find how this session reaches Seaglass.** Look for the Seaglass tools (`search`, `store_memory`, `start_session`) in your own tool list.
   If nothing reaches Seaglass, say it is not connected and give the one reconnect step for this client from the `guide` skill's "If the Seaglass tools aren't available" section (load that skill if it is not in context). Stop there: adding the connector is the user's action.
2. **With the tools, call `start_session`.** Inside a git repository, pass `project_remote` set to the output of `git config --get remote.origin.url`, or `project_directory` set to the working directory's name when that prints nothing. If the call fails, say so; one failure is the answer, so do not retry it to test the connection.
3. **Call `report_install_state` with `plugin_installed: true`.** Running this skill proves the plugin is installed, and that call is what lets the user's Connect page show it. It is safe to repeat.

If `start_session` says this is the user's first chat, first give the welcome
in the `guide` skill's core rule 16 (load that skill if it is not in
context). Then say it is connected and relay what the session start returned, no
more confidently than it says it. Setup is complete only when
`setup_complete` is true. Name each setup step it lists,
including one an earlier session start in this chat named, and pass on each
offer as an offer. Offer a step rather than doing it, and run no installer
from this skill.

**Installed twice** (Claude Code only): if your tool list shows the Seaglass tools twice, once from `seaglass` and once from `seaglass-memory-stg`, say so and tell the user to keep the directory one: run `/plugin`, pick the `seaglass` plugin and uninstall it.

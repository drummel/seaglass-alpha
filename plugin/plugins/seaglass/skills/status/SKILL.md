---
name: status
description: Report whether this client is actually connected to Seaglass, and what to run if it isn't. Use when the user types /status, asks "is Seaglass working", "am I connected", or "why isn't Seaglass saving anything".
disable-model-invocation: true
---

# Seaglass connection status

1. **Find how this session reaches Seaglass.** Look for the Seaglass tools (`search`, `store_memory`, `start_session`) in your own tool list.
   When the session context names the `seaglass` CLI as the transport, or the tools are missing and you have a shell, run `seaglass session start --json`. That call is the check, not `seaglass auth status`, which never contacts Seaglass, or `seaglass whoami`, which does not return the session. Run it even when the session context already carries a session start, since it shows the connection as it is now. If it succeeds, this session is connected through the CLI: skip step 2, since it returns what `start_session` does, and step 3 too when you have no Seaglass tools. If it fails, say why (not installed, or signed out on exit code 5), and use the tools if you have them.
   If nothing reaches Seaglass, say it is not connected and give the one reconnect step for this client from the `guide` skill's "If the Seaglass tools aren't available" section (load that skill if it is not in context). Stop there: adding the connector is the user's action.
2. **With the tools, call `start_session`.** Inside a git repository, pass `project_remote` set to the output of `git config --get remote.origin.url`, or `project_directory` set to the working directory's name when that prints nothing. If the call fails, say so; one failure is the answer, so do not retry it to test the connection.
3. **Call `report_install_state` with `plugin_installed: true`.** Running this skill proves the plugin is installed, and that call is what lets the user's Connect page show it. It is safe to repeat.

If `start_session` says this is the user's first chat, first give the welcome
in the `guide` skill's core rule 16 (load that skill if it is not in
context). Then say it is connected and relay what the session start returned, no
more confidently than it says it. Setup is complete only when
`setup_complete` is true. Name each setup step it lists,
even an optional one such as installing the CLI,
including one an earlier session start in this chat named, and pass on each
offer as an offer. Offer a step rather than doing it, and run no installer
from this skill.

The `seaglass` CLI is optional, so never call Seaglass broken because it is absent. If it is installed but signed out and the user wants it, offer once to run `seaglass auth login` (it opens a browser), and run it on yes.


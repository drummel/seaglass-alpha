---
name: search
description: Search Seaglass for the text after the command and show what it finds. Invoked by the user as /search [text].
disable-model-invocation: true
argument-hint: [what to search for]
---

# Search Seaglass

The text to search for: $ARGUMENTS

If that line holds an unfilled placeholder, search for what the user typed after
the command.

With no text, ask what to search for and stop.

1. **Run one Seaglass search on that text,** as the user wrote it, with the `search` tool.
   When the session context names the `seaglass` CLI as the transport, or the tools are not loaded and you have a shell, run it as the `cli` skill spells it.
2. **Show what it found,** briefly, with a link to each page, as the `guide` skill's core rules 9 and 15 set out (load that skill if it is not in context). If the result asks which page the text meant, put that question to the user.

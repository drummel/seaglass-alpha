---
name: store
description: Save the text after the command to Seaglass and say what was saved. Invoked by the user as /store [text].
disable-model-invocation: true
argument-hint: [what to save]
---

# Store in Seaglass

The text to save: $ARGUMENTS

If that line holds an unfilled placeholder, save what the user typed after the
command.

With no text, ask what to save and stop.

1. **Save that text,** with `store_memory`, or `store_document` when it is a pasted document. The user's request is the yes to saving it. The `guide` skill's core rules hold for this write as for any other: what a correction replaces, which library it goes in, and what is never stored (load that skill if it is not in context).
   When the session context names the `seaglass` CLI as the transport, or the tools are not loaded and you have a shell, save it as the `cli` skill spells it.
2. **Report from the receipt,** as core rules 8 and 15 set out.

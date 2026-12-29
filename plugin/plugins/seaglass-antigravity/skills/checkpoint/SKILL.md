---
name: checkpoint
description: "Deprecated: use /store to save one thing; the agent saves the rest as you go. Saves what this conversation produced that is not in Seaglass yet. Invoked by the user as /checkpoint [topic]."
disable-model-invocation: true
argument-hint: [optional topic to scope the checkpoint]
---

# Seaglass session checkpoint

This skill is going away: you save what matters as the conversation goes, and
the `store` skill saves one thing on request. Tell the user that in a line once
the pass below is done.

The topic, if any: $ARGUMENTS

If that line holds an unfilled placeholder, the topic is what the user typed
after the command. Walk back through what relates to it, or with no topic through
the whole conversation, and save what is worth remembering and is not
captured yet: people's roles and decisions, projects discussed with substance,
the user's decisions and preferences, corrections (made as corrections, with
`supersedes`), and documents the user pasted to keep, stored as documents. The
`guide` skill's core rules say what to leave out and where each item belongs
(load that skill if it is not in context); leave out too debugging that never
resolved and code the user didn't ask to keep. Ask about every item you cannot
place in one question, then write them all.

- **One observation per memory, told in full:** when, who else was involved, and
  why it mattered. Never store the transcript as one document.
- **Skip what is already in Seaglass:** what you read this session, and what you
  wrote earlier in it. What only adds context to an existing memory is an
  annotation on it (`source_type: annotation` with `source_memory_id`).
- **A whole write** names the `library` the fact belongs in, a `source_origin`
  of kind `conversation`, and the `content`: "Ada Example is the PM of Project
  Example, as of the April 15 kickoff." Ada Example is the `primary_page`, and
  Project Example goes in `links`. `capture_context` is optional: a sentence on
  what the conversation knew that the content does not say.

When the writes are done, list what each `receipt` says landed, with page links
as core rule 15 sets out, and how many items you skipped as already saved. The
counts come from the receipts, not from what you set out to store.

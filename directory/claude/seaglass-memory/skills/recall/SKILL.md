---
name: recall
description: "Deprecated: use /search. Loads Seaglass context on a topic into the conversation. Invoked by the user as /recall [topic]."
disable-model-invocation: true
argument-hint: [optional topic, person, or project]
---

# Seaglass session recall

This skill is going away; the `search` skill replaces it. Do what follows, then
say so in one line.

The focus: $ARGUMENTS

If that line holds an unfilled placeholder, the focus is whatever followed the
command. Read it. With no focus, work from what the conversation shows:

1. If it has named a person, project, or topic, read each one, three reads at
   most.
2. If it is brand-new with nothing concrete yet, say who the user is from the
   profile you were given at session start (or the `seaglass://profile`
   resource, if your host can read resources), and offer a one-line "ask me
   about a person, project, or topic".

Don't dump whole wiki pages: summarize each source in two to four bullets and
cite each page as the `guide` skill's core rule 15 does (load that skill if it
is not in context). Go one level into cross-links, then ask the user where to go
next rather than expanding every link. When a read asks you to choose between
pages the name matched, put the question to the user and stop.

# Seaglass Memory

Seaglass keeps a memory of your work that you, your team and the AI tools you
connect can read and add to. With this plugin, Claude can search that memory
when you ask about a person, project or past decision, and save the decisions,
preferences and corrections you state, saying in one line what it saved. Seaglass
files what is saved onto wiki pages you can read, edit and share in the Seaglass
web app.

## What the plugin contains

- **One remote connector**, the Seaglass MCP server at
  `https://api-stg.seaglassai.com/mcp`. It is the only server the plugin connects
  to. You sign in to Seaglass in your browser the first time Claude connects; the
  plugin stores no credential of its own.
- **Three commands**: `search` (look something up in Seaglass), `store` (save
  the text after it) and `status` (whether this client is connected, and the
  one step to fix it if not). A fourth, `recall`, is deprecated: use `search`.
- **One skill Claude reads by itself**: `guide` (when to search and when to
  save).

The plugin contains no hooks, scripts or binaries. Where Claude has a shell, as
in Claude Code, it can run a `curl` command that uploads an image file you want
attached, and Seaglass may offer its command-line tool, which is installed only
if you agree.

## What Seaglass receives

Only what a tool call carries and any image Claude attaches. A tool call carries
the search terms Claude sends, the memories and documents it saves, and the
documents you choose to import from a source you connected. When Claude attaches
an image to a memory or document, Seaglass receives the image, or downloads it
from the web address Claude gives, and sends it to an outside service for an
automatic check before saving it. The plugin does not read your conversation
history or Claude's own memory, and it reads a project's files only if you
accept Seaglass's offer to import that project. What Seaglass does with that
data is in the
[privacy policy](https://stg.seaglassai.com/privacy).

## Try it

- "What does Seaglass know about me and my work so far, and what's missing that would help you most?"
- "Save to Seaglass how I like updates: the decision first, then what's still open and who owns it."
- "I'm starting a new project. Ask me what you should know about it, then save my answers to Seaglass."

## Support

Help, account and data questions: [https://stg.seaglassai.com/support](https://stg.seaglassai.com/support).
Terms: [https://stg.seaglassai.com/terms](https://stg.seaglassai.com/terms).

Licensed under the Apache License 2.0; see `LICENSE`.

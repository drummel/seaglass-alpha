#!/bin/bash
# SessionEnd hook for the seaglass plugin. Claude Code, Codex (which reads the
# same hooks.json), and Cursor, Gemini CLI and Grok Build (whose hooks files
# pass `cursor`, `gemini` or `grok` as the first argument). Gemini does not
# wait for SessionEnd, so there this is best effort. Antigravity has no
# session-end event.
#
# Codex's Stop is turn-scope (it fires after every assistant response), so it
# is never mapped to `session end`; Codex's own SessionEnd event runs this hook.
#
# On every host this hook closes the agent_sessions row. Best-effort: empty id,
# missing CLI, or any CLI error is silent; the session then stays open, since
# nothing on the server closes a session for being idle.
set -uo pipefail
SG_HOOK_HOST="${1:-}"
. "${BASH_SOURCE[0]%/*}/lib/runtime.sh"

INPUT_JSON="$(cat 2>/dev/null || true)"
SESSION_ID="$(sg_session_id "$INPUT_JSON")"

if [[ -z "$SESSION_ID" ]] || ! command -v seaglass >/dev/null 2>&1; then
    exit 0
fi

sg_with_timeout 15 seaglass session end --client-session-id "$SESSION_ID" >/dev/null 2>&1 || true
exit 0

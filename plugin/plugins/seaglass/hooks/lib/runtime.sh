#!/bin/bash
# Host-neutral runtime helpers shared by the Seaglass session hooks
# (session-start.sh / session-end.sh). Sourced, not run.
#
# Works under Claude Code (CLAUDE_PLUGIN_ROOT / CLAUDE_ENV_FILE), ChatGPT/Codex
# (PLUGIN_ROOT / PLUGIN_DATA, with CLAUDE_* aliases set for compatibility), and
# Cursor, Gemini CLI, Antigravity and Grok Build, which name themselves with a
# `cursor`, `gemini`, `agy` or `grok` argument in their hooks files because they
# document no variable a script could tell them apart by.

# The host a script was started by, from its first argument ("cursor",
# "gemini", "agy", "grok"), set by each hook before it sources this file.
SG_HOOK_HOST="${SG_HOOK_HOST:-}"

# The plugin's writable data dir, kept across sessions (PLUGIN_DATA on Codex,
# CLAUDE_PLUGIN_DATA as its alias); fall back to a stable config path so the
# hooks work even if neither is set. Only the one-time CLI offer writes here.
sg_data_dir() {
    printf '%s' "${PLUGIN_DATA:-${CLAUDE_PLUGIN_DATA:-$HOME/.config/seaglass/plugin-state}}"
}

# A plugin-wide flag that outlives the session (e.g. a one-time offer was made).
sg_flag_set() {
    local dir
    dir="$(sg_data_dir)/flags"
    mkdir -p "$dir" 2>/dev/null || return 0
    : >"$dir/$1" 2>/dev/null || return 0
}

# True when the flag was set by an earlier session.
sg_flag_get() {
    [[ -f "$(sg_data_dir)/flags/$1" ]]
}

# True on the Cursor host.
sg_is_cursor_host() {
    [[ "$SG_HOOK_HOST" == "cursor" ]]
}

# True on the Gemini CLI host, whose extension's hooks.json passes `gemini` as
# the first argument.
sg_is_gemini_host() {
    [[ "$SG_HOOK_HOST" == "gemini" ]]
}

# True on the Antigravity host (the `agy` CLI and the desktop app), whose
# plugin's hooks.json passes `agy` as the first argument.
sg_is_agy_host() {
    [[ "$SG_HOOK_HOST" == "agy" ]]
}

# True on the Grok Build host, whose plugin manifest points at
# hooks/grok-hooks.json, which passes `grok` as the first argument.
sg_is_grok_host() {
    [[ "$SG_HOOK_HOST" == "grok" ]]
}

# True on the Claude host. Claude Code uniquely exposes CLAUDE_ENV_FILE (a
# writable env file); Codex sets the CLAUDE_PLUGIN_ROOT/DATA aliases but not
# CLAUDE_ENV_FILE, so this reliably discriminates the host.
sg_is_claude_host() {
    [[ -n "${CLAUDE_ENV_FILE:-}" ]]
}

# The chat's id from a hook's stdin JSON: `session_id`, or on Cursor the
# `conversation_id` it also sends, or on Grok Build its camelCase `sessionId`,
# whichever is present first; on Grok Build only, then the GROK_SESSION_ID it
# also sets. Antigravity's id is not read: no hook there has a use for it.
# Usage: sg_session_id "$INPUT_JSON"
sg_session_id() {
    local id
    id="$(sg_json_field "$1" session_id)"
    [[ -n "$id" ]] || id="$(sg_json_field "$1" conversation_id)"
    [[ -n "$id" ]] || id="$(sg_json_field "$1" sessionId)"
    if [[ -z "$id" ]] && sg_is_grok_host; then
        id="${GROK_SESSION_ID:-}"
    fi
    printf '%s' "$id"
}

# Parse a string field from a hook's stdin JSON.
# Usage: sg_json_field "$INPUT_JSON" session_id
sg_json_field() {
    printf '%s' "$1" | python3 -c '
import json, sys
try:
    data = json.load(sys.stdin)
except Exception:
    data = {}
print(data.get(sys.argv[1]) or "")
' "$2" 2>/dev/null || true
}

# Run a command under a wall-clock limit where the host can enforce one.
# GNU coreutils `timeout` is on every Linux box; stock macOS has neither it
# nor Homebrew's `gtimeout` unless the user installed coreutils. Falling back
# to running the command unbounded keeps the hook working there: the CLI
# calls it wraps are short and have their own network timeouts, and the
# alternative (every call failing) silently turned off the CLI-mode session
# start for every Mac user.
# Usage: sg_with_timeout <seconds> <command> [args...]
sg_with_timeout() {
    local secs="$1"
    shift
    if command -v timeout >/dev/null 2>&1; then
        timeout "$secs" "$@"
    elif command -v gtimeout >/dev/null 2>&1; then
        gtimeout "$secs" "$@"
    else
        "$@"
    fi
}

#!/bin/sh
# Tells Lately whether Claude Code is working, waiting for you, or done.
# Called by Claude Code hooks with JSON on standard input.
#
# Two promises:
# - It prints nothing and always exits 0. The output of a UserPromptSubmit hook would become part of
#   Claude's context, and another exit code could disturb the session.
# - It stores the state, the folder name and the time. Prompts, commands and file contents never reach the disk.

exec >/dev/null 2>&1
trap 'exit 0' EXIT HUP INT TERM
umask 077

jq=/usr/bin/jq
[ -x "$jq" ] || jq=$(command -v jq) || exit 0

# Line 1: the session, reduced to letters, digits and dashes so that it is safe as a file name.
# Line 2: the record to store, or "remove", or nothing for events that do not matter.
# Commands in $() cannot redirect the outer output, so this is the only text that is ever read back.
answer=$("$jq" -r --arg project "${CLAUDE_PROJECT_DIR:-}" '
  def state:
    if . == "UserPromptSubmit" or . == "PostToolUse" or . == "PostToolUseFailure" then "running"
    elif . == "PermissionRequest" then "waiting"
    elif . == "Stop" or . == "StopFailure" then "finished"
    else null end;
  (.hook_event_name // "" | tostring) as $event
  | ((.background_tasks // []) | length) as $background
  | (if $project != "" then $project else (.cwd // "" | tostring) end) as $path
  | (.session_id // "" | tostring | gsub("[^A-Za-z0-9-]"; "") | .[0:64]),
    (if $event == "SessionEnd" or $event == "Interrupt" then "remove"
     elif ($event | state) == null then ""
     else {
       # A turn that left background work behind is not over.
       state: (if $event == "Stop" and $background > 0 then "running" else ($event | state) end),
       folder: ($path | sub("/+$"; "") | split("/") | last // "" | .[0:80]),
       updated: (now | floor)
     } | tojson end)
') || exit 0

session=$(printf '%s\n' "$answer" | sed -n 1p)
record=$(printf '%s\n' "$answer" | sed -n 2p)
[ -n "$session" ] && [ -n "$record" ] || exit 0

folder="$HOME/Library/Application Support/Lately/agents"
file="$folder/$session.json"

if [ "$record" = "remove" ]; then
  rm -f "$file"
  exit 0
fi

# Written next to its final place and then renamed, so Lately never reads half a file.
mkdir -p "$folder" || exit 0
draft="$folder/.$session.$$"
printf '%s\n' "$record" > "$draft" && mv -f "$draft" "$file" || rm -f "$draft"
exit 0

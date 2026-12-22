#!/bin/sh
# Runs lately-hook.sh against a throwaway home folder and checks both of its promises.
cd "$(dirname "$0")" || exit 1
home=$(mktemp -d) || exit 1
trap 'rm -rf "$home"' EXIT
agents="$home/Library/Application Support/Lately/agents"
failures=0

run() { output=$(printf '%s' "$1" | HOME="$home" CLAUDE_PROJECT_DIR="$2" ./lately-hook.sh 2>&1); code=$?; }
check() {
  if [ "$2" = "$3" ]; then echo "ok    $1"; else echo "FAIL  $1: expected '$3', got '$2'"; failures=$((failures + 1)); fi
}
quiet() { check "$1 prints nothing" "$output" ""; check "$1 exits 0" "$code" 0; }
field() { /usr/bin/jq -r ".$2" "$agents/$1.json" 2>/dev/null; }

run '{"session_id":"abc-1","hook_event_name":"UserPromptSubmit","cwd":"/Users/me/my \"odd\" app","prompt":"SECRET"}'
quiet "a prompt"
check "a prompt means running" "$(field abc-1 state)" running
check "the folder name is escaped" "$(field abc-1 folder)" 'my "odd" app'
check "the prompt is not stored" "$(grep -c SECRET "$agents/abc-1.json")" 0

run '{"session_id":"abc-1","hook_event_name":"PermissionRequest","cwd":"/x/lately","tool_input":{"command":"SECRET","a":null}}'
quiet "a permission request"
check "a permission request means waiting" "$(field abc-1 state)" waiting
check "the command is not stored" "$(grep -c SECRET "$agents/abc-1.json")" 0

run '{"session_id":"abc-1","hook_event_name":"PostToolUse","cwd":"/x/lately/deep"}' /x/lately
check "the project folder wins over the current one" "$(field abc-1 folder)" lately
run '{"session_id":"abc-1","hook_event_name":"Stop","cwd":"/x/lately","background_tasks":[{"id":"1"}]}'
check "background work keeps it running" "$(field abc-1 state)" running
run '{"session_id":"abc-1","hook_event_name":"Stop","cwd":"/x/lately","background_tasks":[]}'
quiet "a stop"
check "a stop means finished" "$(field abc-1 state)" finished
run '{"session_id":"abc-1","hook_event_name":"SessionEnd","cwd":"/x/lately"}'
quiet "the end"
check "the end removes the file" "$(ls -A "$agents")" ""

run '{"session_id":"../../../../evil","hook_event_name":"Stop","cwd":"/x/lately"}'
quiet "a path as session"
check "a path as session stays inside" "$(ls -A "$agents")" evil.json
rm -f "$agents/evil.json"

for input in '' 'not json' '[]' 'null' '{}' '{"session_id":"/../","hook_event_name":"Stop"}' \
  '{"session_id":"abc","hook_event_name":"Unknown"}' '{"session_id":{"a":1},"hook_event_name":7}'; do
  run "$input"
  quiet "input <$input>"
done
check "bad input leaves nothing behind" "$(ls -A "$agents")" ""

chmod 500 "$agents"
run '{"session_id":"abc-1","hook_event_name":"Stop","cwd":"/x/lately"}'
quiet "a folder without write access"
chmod 700 "$agents"

echo "$failures failures"
[ "$failures" -eq 0 ]

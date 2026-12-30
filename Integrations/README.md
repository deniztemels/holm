# Claude Code in the island

Holm can show whether Claude Code is working, waiting for you, or done. The island only tells you. It never approves anything, because a permission should not be granted without reading the whole command in the terminal.

## Set up

1. Copy the script to a place that does not move:

   ```sh
   mkdir -p ~/.claude/hooks
   cp Integrations/holm-hook.sh ~/.claude/hooks/holm-hook.sh
   chmod +x ~/.claude/hooks/holm-hook.sh
   ```

2. Add this to `~/.claude/settings.json`. If the file already has a `hooks` section, add these events to it.

   ```json
   {
     "hooks": {
       "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/holm-hook.sh", "timeout": 5 }] }],
       "PostToolUse": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/holm-hook.sh", "timeout": 5 }] }],
       "PostToolUseFailure": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/holm-hook.sh", "timeout": 5 }] }],
       "PermissionRequest": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/holm-hook.sh", "timeout": 5 }] }],
       "Stop": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/holm-hook.sh", "timeout": 5 }] }],
       "StopFailure": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/holm-hook.sh", "timeout": 5 }] }],
       "Interrupt": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/holm-hook.sh", "timeout": 5 }] }],
       "SessionEnd": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/holm-hook.sh", "timeout": 5 }] }]
     }
   }
   ```

3. Type `/hooks` in Claude Code to check that the hooks are listed. `Interrupt` needs Claude Code 2.1.335 or later; leave it out on older versions.

## What the island shows

| Hook | State |
|---|---|
| `UserPromptSubmit`, `PostToolUse`, `PostToolUseFailure` | Working. Hidden after 30 minutes without news. |
| `PermissionRequest` | Waiting for you. The island opens for a moment. |
| `Stop`, `StopFailure` | Done, for 10 minutes. With background work left, it still counts as working. |
| `Interrupt`, `SessionEnd` | Nothing. |

After you approve a command, the island keeps saying that Claude needs you until that command has finished. Claude Code has no hook for the moment of approval.

## Privacy

The script writes one small file per session to `~/Library/Application Support/Holm/agents`. It holds the state, the name of the project folder and the time. Prompts, commands and file contents are not stored. Holm deletes files that have not changed for a day. The script needs `jq`, which is part of macOS 15 and later.

`Integrations/test-hook.sh` checks the script against a temporary home folder.

## Remove

Delete the entries from `~/.claude/settings.json`, then delete `~/.claude/hooks/holm-hook.sh` and the `agents` folder.

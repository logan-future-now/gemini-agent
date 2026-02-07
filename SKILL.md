---
name: gemini-agent
description: Use Google Gemini CLI as a sub-agent for tasks. Run prompts non-interactively with session continuity via --resume. Use when delegating work to Gemini, running Gemini as a coding agent, or maintaining multi-turn Gemini conversations from the command line.
---

# Gemini Agent

Run `gemini-cli` non-interactively with session persistence. Each call returns JSON with a `session_id` for multi-turn continuity.

## Wrapper Script

**Location:** `scripts/gemini-agent.sh`

### New session
```bash
scripts/gemini-agent.sh "Your prompt here"
```

### Resume session
```bash
scripts/gemini-agent.sh "Follow-up prompt" SESSION_ID
```

### Options
```bash
scripts/gemini-agent.sh "prompt" --model gemini-2.5-pro    # Override model
scripts/gemini-agent.sh "prompt" --yolo                     # Auto-approve tool use
scripts/gemini-agent.sh "prompt" --sandbox                  # Run in sandbox mode
scripts/gemini-agent.sh "prompt" --yolo SESSION_ID          # Resume + yolo
scripts/gemini-agent.sh --list-sessions                     # List sessions
```

Options must come before positional args (prompt, session_id).

## JSON Response

Every call returns:
```json
{
  "session_id": "uuid",
  "response": "text response",
  "stats": { "models": {}, "tools": {}, "files": {} }
}
```

Extract `session_id` from the response to resume:
```bash
SESSION=$(scripts/gemini-agent.sh "Start a task" | jq -r '.session_id')
scripts/gemini-agent.sh "Continue the task" "$SESSION"
```

## Multi-Turn Pattern

1. Send initial prompt → capture `session_id` from JSON
2. Parse `response` for the answer
3. Send follow-up with same `session_id` to continue conversation
4. Repeat as needed — Gemini retains full conversation context

## When to Use --yolo

Use `--yolo` when Gemini needs to execute shell commands or modify files autonomously (e.g., coding tasks). Without it, tool calls require interactive approval which won't work in non-interactive mode.

## Error Handling

On failure, output is:
```json
{"error": true, "exit_code": N, "output": "error message"}
```

Check exit code: 0=success, 1=error, 2=invalid args, 127=missing dependency.

## Dependencies

- `gemini-cli` (`pnpm add -g @google/gemini-cli`)
- `jq` (`apt install jq`)
- `GEMINI_BIN` env var to override gemini binary path (optional)

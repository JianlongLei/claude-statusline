# claude-statusline

Claude Code status line + shell prompt fallback showing real-time usage quota.

## What it does

- **`statusline.sh`** — injected into the Claude Code status bar via `settings.json`.
  Shows 5-hour / 7-day usage bars with reset countdowns (Pro/Max), or session cost (API users), plus context window usage.
  Also writes a cache file (`~/.claude/statusline-cache.json`) each time Claude Code queries it.

- **`statusline-fallback.sh`** — reads the cache and prints a compact quota summary in your shell prompt when Claude Code is not running. Output is suppressed if the cache is missing or older than 24 hours.

## Installation

```bash
# 1. Copy scripts
cp statusline.sh ~/.claude/statusline.sh
cp statusline-fallback.sh ~/.claude/statusline-fallback.sh
chmod +x ~/.claude/statusline.sh ~/.claude/statusline-fallback.sh

# 2. Point Claude Code at the status line script
cp settings.json ~/.claude/settings.json
# (or merge the "statusLine" key into your existing settings.json)

# 3. Add the fallback to your shell prompt (~/.zshrc or ~/.bashrc)
echo 'RPROMPT='"'"'$(/root/.claude/statusline-fallback.sh)'"'"'' >> ~/.zshrc
```

## Status bar output (inside Claude Code)

```
[claude-sonnet-4-6] 5h ▓▓▓░░░░░░░ 30% ↺2h15m  7d ▓░░░░░░░░░ 10% ↺5d03h  ctx ░░░░░░░░░░ 2%
```

## Shell prompt fallback (outside Claude Code)

```
[claude] 5h ▓▓▓░░░░░░░ 30% ↺2h15m  7d ▓░░░░░░░░░ 10% ↺5d03h
```

Colors: green < 60%, yellow 60–84%, red ≥ 85%.

#!/bin/bash
# Claude Code quota fallback for shell prompt
# Reads the cache written by ~/.claude/statusline.sh and prints a compact
# usage summary. Intended to be called from PS1/RPROMPT when Claude Code
# is not actively running.
#
# Usage in ~/.zshrc (add to RPROMPT or PS1):
#   RPROMPT='$(/root/.claude/statusline-fallback.sh)'
#
# The output is suppressed (empty string) if the cache is missing or stale
# (older than 24 hours).

CACHE_FILE="$HOME/.claude/statusline-cache.json"

python3 - "$CACHE_FILE" <<'PYEOF'
import sys, json, time, os

cache_file = sys.argv[1] if len(sys.argv) > 1 else None

if not cache_file or not os.path.exists(cache_file):
    sys.exit(0)

try:
    with open(cache_file) as f:
        c = json.load(f)
except Exception:
    sys.exit(0)

# Suppress if data is older than 24 hours
age = int(time.time()) - int(c.get('updated_at', 0))
if age > 86400:
    sys.exit(0)

# ── ANSI ──────────────────────────────────────────────────
GREEN  = '\033[32m'
YELLOW = '\033[33m'
RED    = '\033[31m'
RESET  = '\033[0m'
DIM    = '\033[2m'

def pct_color(pct):
    p = int(pct or 0)
    if p >= 85:  return RED
    if p >= 60:  return YELLOW
    return GREEN

def bar(pct):
    p = min(int(pct or 0), 100)
    filled = p * 10 // 100
    return '▓' * filled + '░' * (10 - filled)

def countdown(ts):
    diff = int(ts or 0) - int(time.time())
    if diff <= 0: return 'soon'
    h, rem = divmod(diff, 3600)
    m = rem // 60
    return f'{h}h{m:02d}m' if h > 0 else f'{m}m'

mode = c.get('mode', 'api')

if mode == 'subscription':
    fh    = int(c.get('five_hour', {}).get('used_percentage', 0) or 0)
    sd    = int(c.get('seven_day',  {}).get('used_percentage', 0) or 0)
    fh_ts = c.get('five_hour', {}).get('resets_at', 0)
    sd_ts = c.get('seven_day',  {}).get('resets_at', 0)

    fh_cd = countdown(fh_ts)
    sd_cd = countdown(sd_ts)

    print(
        f"{DIM}[claude]{RESET} "
        f"5h {pct_color(fh)}{bar(fh)} {fh}%{RESET} {DIM}↺{fh_cd}{RESET}  "
        f"7d {pct_color(sd)}{bar(sd)} {sd}%{RESET} {DIM}↺{sd_cd}{RESET}"
    )
else:
    cost = float(c.get('cost_usd', 0) or 0)
    print(f"{DIM}[claude] last session: ${cost:.4f}{RESET}")
PYEOF

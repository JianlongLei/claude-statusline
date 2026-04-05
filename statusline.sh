#!/bin/bash
# Claude Code status line
# Pro/Max subscriptions: show 5-hour / 7-day usage bars + reset countdown
# API users: show session cost
# Detected automatically via presence of rate_limits field
# Also writes a cache file for use by the shell fallback prompt

CACHE_FILE="$HOME/.claude/statusline-cache.json"
INPUT=$(cat)

python3 - "$INPUT" "$CACHE_FILE" <<'PYEOF'
import sys, json, time, math, os

raw       = sys.argv[1] if len(sys.argv) > 1 else "{}"
cache_file = sys.argv[2] if len(sys.argv) > 2 else None

try:
    d = json.loads(raw)
except Exception:
    d = {}

# ── ANSI ──────────────────────────────────────────────────
GREEN  = '\033[32m'
YELLOW = '\033[33m'
RED    = '\033[31m'
RESET  = '\033[0m'
BOLD   = '\033[1m'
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

model = d.get('model', {}).get('display_name', 'Claude')
ctx   = int(d.get('context_window', {}).get('used_percentage', 0) or 0)

rl = d.get('rate_limits', {})
fh_data = rl.get('five_hour') if rl else None
sd_data = rl.get('seven_day') if rl else None

if fh_data and fh_data.get('used_percentage') is not None:
    # ── Pro / Max mode ───────────────────────────────────
    fh  = int(fh_data.get('used_percentage', 0) or 0)
    sd  = int((sd_data or {}).get('used_percentage', 0) or 0)
    fh_ts = fh_data.get('resets_at', 0)
    sd_ts = (sd_data or {}).get('resets_at', 0)

    fh_cd = countdown(fh_ts)
    sd_cd = countdown(sd_ts)

    print(
        f"{BOLD}[{model}]{RESET} "
        f"5h {pct_color(fh)}{bar(fh)} {fh}%{RESET} {DIM}↺{fh_cd}{RESET}  "
        f"7d {pct_color(sd)}{bar(sd)} {sd}%{RESET} {DIM}↺{sd_cd}{RESET}  "
        f"ctx {pct_color(ctx)}{bar(ctx)} {ctx}%{RESET}"
    )

    # Write cache for shell fallback
    if cache_file:
        cache = {
            "mode": "subscription",
            "updated_at": int(time.time()),
            "five_hour": {"used_percentage": fh, "resets_at": fh_ts},
            "seven_day":  {"used_percentage": sd, "resets_at": sd_ts},
        }
        try:
            with open(cache_file, 'w') as f:
                json.dump(cache, f)
        except Exception:
            pass
else:
    # ── API user mode ─────────────────────────────────────
    cost = d.get('cost', {}).get('total_cost_usd', 0) or 0
    print(
        f"{BOLD}[{model}]{RESET} "
        f"{DIM}session{RESET} ${cost:.4f}  "
        f"ctx {pct_color(ctx)}{bar(ctx)} {ctx}%{RESET}"
    )

    # Write cache for shell fallback
    if cache_file:
        cache = {
            "mode": "api",
            "updated_at": int(time.time()),
            "cost_usd": cost,
        }
        try:
            with open(cache_file, 'w') as f:
                json.dump(cache, f)
        except Exception:
            pass
PYEOF

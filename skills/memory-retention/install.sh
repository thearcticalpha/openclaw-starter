#!/usr/bin/env bash
# install.sh - wire up automatic memory retention. Idempotent, safe to re-run.
#
# Interactive by default. For unattended use, set any of these first:
#   MEMORY_REPO     path to the real memory repo      (default ~/agent-memory)
#   RUNTIME_PATH    path the agent runtime expects    (default ~/.openclaw/workspace/memory)
#   REMOTE_URL      optional git remote               (default none, local-only)
#   GIT_NAME        commit author name
#   GIT_EMAIL       commit author email
#   NONINTERACTIVE  set to 1 to accept all defaults

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

ask() { # ask VAR "prompt" "default"
  local var="$1" prompt="$2" default="$3" reply
  if [ -n "${!var:-}" ] || [ "${NONINTERACTIVE:-0}" = "1" ]; then
    printf -v "$var" '%s' "${!var:-$default}"
  else
    read -r -p "$prompt [$default]: " reply || reply=""
    printf -v "$var" '%s' "${reply:-$default}"
  fi
}

echo "== Memory retention setup =="
ask MEMORY_REPO  "Local path for the memory repo"      "$HOME/agent-memory"
ask RUNTIME_PATH "Path your agent runtime reads memory from" "$HOME/.openclaw/workspace/memory"
ask REMOTE_URL   "Git remote URL (blank for local-only)" ""
ask GIT_NAME     "Git commit name"                     "$(git config user.name  2>/dev/null || echo 'Agent User')"
ask GIT_EMAIL    "Git commit email"                    "$(git config user.email 2>/dev/null || echo 'agent@localhost')"

MEMORY_REPO="${MEMORY_REPO/#\~/$HOME}"
RUNTIME_PATH="${RUNTIME_PATH/#\~/$HOME}"

# --- 1. the real repo -------------------------------------------------------
mkdir -p "$MEMORY_REPO"
if [ ! -d "$MEMORY_REPO/.git" ]; then
  git -C "$MEMORY_REPO" init -q
  echo "  initialized git repo at $MEMORY_REPO"
fi

# Scoped to this repo on purpose. Never touch global git config.
git -C "$MEMORY_REPO" config user.name  "$GIT_NAME"
git -C "$MEMORY_REPO" config user.email "$GIT_EMAIL"

if [ ! -f "$MEMORY_REPO/.gitignore" ]; then
  cat > "$MEMORY_REPO/.gitignore" <<'IGN'
.DS_Store
*.env
.env.*
*.key
*.pem
*.p12
id_rsa*
.BACKUP_FAILED
IGN
fi

cp "$SCRIPT_DIR/retention.sh" "$MEMORY_REPO/retention.sh"
chmod +x "$MEMORY_REPO/retention.sh"

if [ -n "$REMOTE_URL" ]; then
  git -C "$MEMORY_REPO" remote remove origin 2>/dev/null || true
  git -C "$MEMORY_REPO" remote add origin "$REMOTE_URL"
  echo "  remote origin -> $REMOTE_URL"
else
  echo "  local-only, git history in $MEMORY_REPO is your backup"
fi

# --- 2. the symlink ---------------------------------------------------------
if [ -L "$RUNTIME_PATH" ]; then
  echo "  symlink already present, leaving it alone"
elif [ -d "$RUNTIME_PATH" ]; then
  if [ -n "$(ls -A "$RUNTIME_PATH" 2>/dev/null)" ]; then
    cp -R "$RUNTIME_PATH/." "$MEMORY_REPO/" 2>/dev/null || true
    mv "$RUNTIME_PATH" "$RUNTIME_PATH.bak.$(date +%s)"
    echo "  migrated existing memory into the repo, old dir kept as .bak"
  else
    rmdir "$RUNTIME_PATH"
  fi
  ln -s "$MEMORY_REPO" "$RUNTIME_PATH"
else
  mkdir -p "$(dirname "$RUNTIME_PATH")"
  ln -s "$MEMORY_REPO" "$RUNTIME_PATH"
fi
echo "  $RUNTIME_PATH -> $MEMORY_REPO"

# --- 3. the trigger ---------------------------------------------------------
SETTINGS="$HOME/.claude/settings.json"
if [ -d "$HOME/.claude" ]; then
  mkdir -p "$HOME/.claude"
  [ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"
  CMD="bash $MEMORY_REPO/retention.sh"
  # Merge into settings.json. Preserves every existing key and hook, dedupes on re-run.
  MEMORY_CMD="$CMD" python3 - "$SETTINGS" <<'PY'
import json, os, sys
path = sys.argv[1]
cmd  = os.environ["MEMORY_CMD"]
try:
    with open(path) as f: cfg = json.load(f)
except Exception:
    cfg = {}
hooks  = cfg.setdefault("hooks", {})
stop   = hooks.setdefault("Stop", [])
if not any(h.get("command") == cmd for e in stop for h in e.get("hooks", [])):
    stop.append({"matcher": "", "hooks": [{"type": "command", "command": cmd}]})
    with open(path, "w") as f: json.dump(cfg, f, indent=2)
    print("  Claude Code Stop hook installed")
else:
    print("  Claude Code Stop hook already present")
PY
else
  cat <<EOF
  No ~/.claude found, so wire the trigger yourself:
    OpenClaw  add to HEARTBEAT.md:  bash $MEMORY_REPO/retention.sh
    cron      crontab -e:           */15 * * * * bash $MEMORY_REPO/retention.sh
EOF
fi

echo
echo "Done. Verify after your next session:"
echo "  git -C $MEMORY_REPO log --oneline -5   # expect 'auto:' commits"
echo "  git -C $MEMORY_REPO status -sb         # 'ahead' means pushes are NOT landing"

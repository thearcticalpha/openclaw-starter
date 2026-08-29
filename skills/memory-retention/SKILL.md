---
name: memory-retention
description: Make agent memory persist and back itself up automatically on every session, instead of relying on you remembering to run a sync command. Covers the symlink layout, the session-end hook, and the failure modes that make naive setups fail silently.
tags: [memory, backup, retention, git, hooks]
---

# Memory Retention

`git-sync` gives you a command you have to remember to run. This skill removes the
remembering. Memory commits and pushes itself when a session ends, so the backup is a
property of the setup rather than a habit.

## Why automatic matters

Agent memory is usually stored **locally only**. There is typically no restorable cloud
copy held by the vendor, so if the disk dies, the memory is gone. A backup that depends
on you running a command by hand is the thing that fails first, and you find out about
it at the worst possible moment.

## The two pieces

### 1. Indirection: put the real repo where you want it

Most agent runtimes hardcode where memory lives. That location is rarely where you want
a git repo. Symlink the runtime's expected path to a normal directory you control:

```bash
# the real repo, anywhere you like
mkdir -p ~/agent-memory && cd ~/agent-memory && git init

# point the runtime's expected memory path at it
ln -s ~/agent-memory <RUNTIME_MEMORY_PATH>
```

Both paths then show identical content. Always run git against the **real directory**,
never through the symlink, because git inside a symlinked path behaves inconsistently
across shells.

Runtime memory paths:
- **OpenClaw**: `~/.openclaw/workspace/memory`
- **Claude Code**: `~/.claude/projects/<encoded-cwd>/memory`, where `<encoded-cwd>` is the
  launch directory with `/` replaced by `-`. `/Users/jane` becomes `-Users-jane`. Memory is
  per launch directory, so repeat for each folder you work from (they can share one repo).

### 2. A trigger that fires without you

Wire `retention.sh` to whatever your runtime fires at session end.

- **Claude Code**: a `Stop` hook in `~/.claude/settings.json`
- **OpenClaw**: call it from `HEARTBEAT.md`, or schedule it with cron
- **Anything else**: cron every 15 minutes is a fine fallback

```json
{
  "hooks": {
    "Stop": [
      {
        "matcher": "",
        "hooks": [
          { "type": "command", "command": "bash ~/agent-memory/retention.sh" }
        ]
      }
    ]
  }
}
```

## The core idiom

```bash
git add -A && \
  (git diff --staged --quiet || \
    (git commit -m "auto: $(date '+%Y-%m-%d %H:%M:%S')" && git push origin main)) || true
```

Each piece earns its place:

- `git add -A` stages everything including deletions and new files.
- `git diff --staged --quiet` exits 0 when nothing is staged. The `||` after it means
  commit and push only run when there is something to commit, so you get no empty-commit noise.
- The trailing `|| true` keeps the hook exiting 0. **A failing backup must never block your
  agent from exiting.**

## The three failure modes that bite

Naive versions of this get all three wrong. `retention.sh` handles them.

**1. Silent failure.** That trailing `|| true` swallows everything: expired token, no
network, rejected push. The hook exits 0 and looks fine while nothing has actually been
backed up in weeks. Keep `|| true` so exit is never blocked, but write a marker file on
failure so the problem is visible:

```bash
... || { date > "$REPO/.BACKUP_FAILED"; true; }
```

Then have something surface that marker: your shell prompt, your statusline, or a
session-start hook. A verification step that can silently fail to SUCCESS is worse than
no verification, because it buys false confidence.

**2. Divergence.** Pushing without pulling first breaks the moment a second machine is
involved, and combined with failure mode 1 it breaks silently and stays broken. Always
`git pull --rebase` before the push.

**3. Single point of failure.** One remote protects you from a dead disk. It does not
protect you from account lockout, a revoked token, or an accidental force push. Add a
second remote, for instance a bare repo on an external drive:

```bash
git init --bare /Volumes/Backup/memory.git
git remote add localbak /Volumes/Backup/memory.git
```

`retention.sh` pushes to every configured remote, so a mirror needs no script changes.

A crash mid-session is **not** a real gap. Session-end hooks do not fire on a crash, but
the next session's `git add -A` sweeps up whatever was left uncommitted. A crash delays
the backup, it does not lose it.

## Install

```bash
bash skills/memory-retention/install.sh
```

Prompts for the repo path, the runtime memory path, and an optional remote. Everything
has a default, it is safe to re-run, and it merges into an existing `settings.json`
rather than clobbering it.

## Keep memory safe to store

- The repo should be **private** if memory holds anything personal. Memory accumulates
  more about you than you expect.
- Never let credentials into memory. Store references, never values.
- `.gitignore` the obvious shapes: `*.env`, `*.key`, `*.pem`, `id_rsa*`.

## Verify it actually works

Do not assume. Confirm:

```bash
git -C ~/agent-memory log --oneline -5    # expect recent "auto:" commits
git -C ~/agent-memory status -sb          # expect no "ahead" marker, meaning pushes land
ls ~/agent-memory/.BACKUP_FAILED          # expect "No such file"
```

The `status -sb` check is the one that matters. Local commits accumulating with an
`ahead` count means committing works and **pushing does not**, which is exactly the
silent failure this skill exists to prevent.

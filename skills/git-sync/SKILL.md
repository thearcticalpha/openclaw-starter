---
name: git-sync
description: Automatically syncs local workspace changes to the remote GitHub repository. Use after significant changes or periodically.
tags: [git, sync, backup, version-control]
---

# Git Sync Skill

Automatically syncs this workspace to GitHub so memory and context survive reinstalls.

## Setup (one-time)

```bash
cd ~/.openclaw/workspace
git init
git remote add origin https://github.com/YOUR_USERNAME/YOUR_REPO.git
git add .
git commit -m "init: workspace"
git push -u origin main
```

## Usage

Run manually or call from heartbeat:

```bash
cd ~/.openclaw/workspace
git add .
git commit -m "sync: $(date +%Y-%m-%d %H:%M)"
git push
```

## Safety
- Add a `.gitignore` to exclude any secrets or large files
- Never commit API keys or credentials directly — use TOOLS.md for references only
- This repo should be **private**

## .gitignore (recommended)

```
node_modules/
*.env
.env.*
*.key
*.pem
__pycache__/
*.pyc
.DS_Store
```

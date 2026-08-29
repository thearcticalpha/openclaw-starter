# OpenClaw Starter Workspace

A ready-to-use OpenClaw agent workspace for software development. Clone this into `~/.openclaw/workspace` to give your agent a solid foundation from day one.

## What's Included

### Core Files
| File | Purpose |
|------|---------|
| `BOOTSTRAP.md` | First-run guide — agent reads this on first boot to find its identity |
| `AGENTS.md` | How the agent operates every session — its operating manual |
| `SOUL.md` | The agent's personality and values |
| `IDENTITY.md` | Name, vibe, emoji — fill in during bootstrap |
| `USER.md` | Info about the human — fill in during bootstrap |
| `MEMORY.md` | Long-term memory — grows over time |
| `TOOLS.md` | Your local setup notes (SSH, project paths, etc.) |
| `HEARTBEAT.md` | Periodic task checklist (leave empty to skip) |

### Skills Included

**Development**
- `memory-retention` — Automatic memory backup on every session (symlink + session-end hook)
- `git-sync` — Manual/on-demand workspace sync to GitHub
- `github` — `gh` CLI patterns for PRs, issues, CI
- `docker-essentials` — Container management
- `ci-cd` — Build/deploy automation
- `infra-as-code` — Terraform / CloudFormation / Pulumi
- `sql-toolkit` — SQLite, PostgreSQL, MySQL patterns

**Frontend & Design**
- `ui-design` — UI fundamentals, patterns, anti-patterns
- `elite-frontend-design` — React/Vue components, landing pages
- `awwwards-design` — Award-level animations and creative UX

**Testing & Quality**
- `test-patterns` — Unit/integration/E2E across Node, Python, Go, Rust
- `testing-patterns` — Framework-specific testing guidance
- `e2e-testing-patterns` — Playwright and Cypress
- `qa-architecture-auditor` — Full QA strategy from scratch
- `security-audit-toolkit` — Dependency scanning, secrets, OWASP

**Research**
- `tavily-search` — AI-optimized web search
- `parallel-deep-research` — Deep multi-source research
- `firecrawl-skills` — Web scraping and crawling
- `agent-browser` — Headless browser automation

## Quick Start

1. **Install OpenClaw** — follow [docs.openclaw.ai](https://docs.openclaw.ai)
2. **Clone this repo** into your workspace:
   ```bash
   git clone https://github.com/YOUR_USERNAME/openclaw-starter ~/.openclaw/workspace
   ```
3. **Start OpenClaw** and chat with your agent
4. The agent will read `BOOTSTRAP.md` and guide you through setup
5. Set up GitHub backup early (see `skills/git-sync/SKILL.md`)

## Memory Backup

Agent memory is stored **locally only**. If the disk dies, it is gone, so back it up.

**Automatic (recommended).** Commits and pushes memory on every session end, so the
backup does not depend on you remembering:

```bash
bash skills/memory-retention/install.sh
```

See `skills/memory-retention/SKILL.md` for the mechanics, and for the three failure modes
(silent push failure, branch divergence, single point of failure) that naive setups miss.

**Manual.** If you would rather run it yourself:

```bash
cd ~/.openclaw/workspace
git add .
git commit -m "sync: $(date +%Y-%m-%d)"
git push
```

Make your workspace repo **private**. MEMORY.md accumulates personal context.

## Customizing

- Edit `SOUL.md` to change how the agent communicates
- Edit `TOOLS.md` to add your project paths and environment specifics
- Add skills from [clawhub.ai](https://clawhub.ai) as you need them
- Everything in `memory/` is auto-managed by the agent

## Community

- Docs: [docs.openclaw.ai](https://docs.openclaw.ai)
- Skills: [clawhub.ai](https://clawhub.ai)
- Discord: [discord.com/invite/clawd](https://discord.com/invite/clawd)

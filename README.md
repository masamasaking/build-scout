# Build Scout

An Agent Skill (SKILL.md format for Claude Code / Codex) that researches what already exists **before** you build — and turns that research into a decision and an implementation plan.

Give it an idea, and Build Scout investigates existing implementations (OSS / GitHub / SDKs / APIs / CLIs / MCP Servers / SaaS / similar products), decides **Adopt / Fork / Compose / Build**, and produces an implementation plan a coding agent can start from immediately. It looks for parts, not just finished products.

[日本語版 README](README.ja.md)

## Why

- **Stop reinventing the wheel** — check the existing landscape first, including reusable parts, not only complete products.
- **Fit over fame** — candidates are scored on requirement fit, maintenance health, license and commercial-use risk, not on star counts.
- **Safe by design** — the whole workflow is read-only. It never clones, forks, installs, or runs external code without human approval.

## How it works

- **Step 0 — Preflight**: verify `gh` authentication and rate limits with the bundled helper.
- **Step 1 — Structure the idea**: turn the idea into a requirement schema (must-haves, tech, constraints, data sensitivity, commercial use), then derive search queries in three layers: finished products, parts, and integration boundaries.
- **Step 2 — Search**: gather candidates via GitHub repository search, GitHub code search (for parts), web search (SaaS / API / SDK / pricing / ToS), and an MCP registry when available.
- **Step 3 — Compare**: measure shortlisted candidates with the helper and score them on an 8-axis rubric (requirement fit, maintenance, license, freshness, code quality, community, commercial use, security). Licenses are translated into commercial-use risk — no license means "not usable", not "free".
- **Step 4 — Decide**: pick exactly one of Adopt / Fork / Compose / Build, with reasons. Even when building from scratch, reference implementations are included.
- **Step 5 — Plan**: write an implementation plan at a granularity a coding agent can execute directly — steps, files to touch, acceptance criteria, verification, and approval points.
- **Step 6 — Report**: output in a fixed 6-part format: conclusion, comparison table, reasons for rejecting the runners-up, reuse scope, build scope, implementation plan.

## Install

Clone this repository into your skills directory:

```bash
# Claude Code
git clone https://github.com/masamasaking/build-scout.git ~/.claude/skills/build-scout

# Codex
git clone https://github.com/masamasaking/build-scout.git ~/.agents/skills/build-scout
```

Prerequisites: the [`gh`](https://cli.github.com/) CLI (authenticated) and `jq`, used by the bundled helper script.

## Usage

Ask your agent in natural language, for example:

- "Build-scout this idea: \<your idea\>"
- "Before I build this, check what already exists."
- "Should I build this myself, or is there something I can reuse?"

The bundled helper (`bin/buildscout.sh`) is read-only and can also be run directly:

```bash
bin/buildscout.sh doctor                      # check gh auth and rate limits
bin/buildscout.sh search "<query>" [limit]    # search repositories (finished products / libraries)
bin/buildscout.sh code   "<query>" [limit]    # search code (parts: functions / modules)
bin/buildscout.sh probe  <owner/repo>         # fetch evaluation metadata for one repository as JSON
```

## Safety

Build Scout is **read-only**. It never automatically:

- clones, forks, or installs anything
- executes external code
- creates issues or pull requests
- pushes, merges, or writes to any repository

Local branch creation, commits, tests, and new files are fine. Anything beyond that is listed as an approval point in the implementation plan, for a human to approve.

## Repository layout

```
SKILL.md                    # the skill itself (workflow, principles, pitfalls)
bin/buildscout.sh           # read-only GitHub search/probe helper (gh + jq)
references/
  requirements-schema.md    # schema for structuring an idea, and how to build search queries
  evaluation-rubric.md      # 8-axis comparison rubric, license risk table, decision matrix
  providers.md              # pluggable search-provider design and extension points
  output-template.md        # the fixed 6-part output format
```

## License

MIT — see [LICENSE](LICENSE).

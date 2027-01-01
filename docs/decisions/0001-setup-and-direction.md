# Decision 0001 — Setup, project theme, and pace

**Date:** 2026-06-25

**Status:** partly superseded. [0002](0002-goal-shift-to-deployment.md) puts deployment topics before
multi-agent work, so the report writer is on hold. [0003](0003-portfolio-repo-and-ollama.md) replaces
Anthropic with local models through Ollama. Docker Compose still applies.

## Context
First session. User wants to learn multi-agent systems hands-on with n8n, locally, using real
Anthropic LLM calls. Three forks were presented with pros/cons.

## Decisions
| Fork | Options offered | **Chosen** | Why |
|------|-----------------|-----------|-----|
| How to run n8n | Docker Compose / `npx` / Cloud | **Docker Compose** | Closest to real deployments; persistent; extensible to Postgres/queue later. |
| Project theme | Analytics assistant / **Research & report writer** / Inbox triage | **Research & report writer** | Best for *seeing* core patterns: supervisor → research agents → writer → critic, plus parallelism & validation. |
| Pace | **Concept-first** / Build-first / Balanced | **Concept-first** | Short teaching note before each build step, then build. |

## Consequences
- Build the n8n stack via `docker-compose.yml` with a persistent named volume.
- Anthropic API key is added by the **user** directly in n8n's credential UI — Claude never reads it.
- Workflows will be exported to `workflows/*.json` for git-friendly versioning (best practice).
- Target architecture for first real build: **supervisor orchestrator → research sub-agent(s) → writer → critic.**

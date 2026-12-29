# Decision 0002: Goal shifts to deployment; fundamentals before agents

**Date:** 2026-11-22

## Context
Second session, five months after 0001. The user restated the goal as: **"be capable of deploying
generative AI solutions."** The June plan (decision 0001) only covered *building* agents locally and
was multi-agent centric. Deployment adds hosting, credentials, versioning, dev/prod promotion,
failure handling, monitoring, output evaluation and cost control.

## Decisions
| Fork | Options offered | **Chosen** | Why |
|------|-----------------|-----------|-----|
| Where to start | Lesson 1 AI agent as planned / plain n8n workflow first | **Plain workflow first** (user: "I just want to have any workflow running first") | An agent hides n8n's core mechanics (items, expressions, branching, errors). |
| Curriculum order | Multi-agent after single agent (0001) / production topics before multi-agent | **Production before multi-agent** (Claude's proposal, not contested) | Multi-agent adds cost and failure modes, not deployment skill. Now optional. |
| After first workflow | A: first AI agent / B: production-ready (webhook auth + error workflow) | **B** (user's pick; Claude recommended A) | User wants the workflow safe before adding LLM spend. |

## Facts verified 2026-11-22 (relevant for consulting use)
- **License (Sustainable Use License):** helping a client set up and run *their own* n8n instance needs
  no commercial license. Hosting clients' workflows and credentials on *your own* instance requires an
  Enterprise license per n8n's support article. Source: https://support.n8n.io/article/can-i-use-your-license-for-my-use-case
- **Git source control and environments** require a Business or Enterprise plan. On the free
  self-hosted edition, versioning = CLI/UI export of workflow JSON.
  Source: https://docs.n8n.io/administer/use-source-control-and-environments

## Consequences
- Revised path: Lesson 0.5 (first workflow, done) → Lesson B (webhook auth + error workflow)
  → Lesson 1 (single AI agent) → further production topics (hosting, evaluation, cost) → multi-agent only if justified.
- `docker-compose.yml` still uses `:latest`; user ran `docker compose pull`, so the June notes
  (v2.27.4) may be stale. Version after pull not yet recorded.
- Open question (unanswered): where would a deployed solution run, and who uses it day to day?
  Decides whether later lessons cover self-hosting n8n in production or n8n as one part of a client stack.

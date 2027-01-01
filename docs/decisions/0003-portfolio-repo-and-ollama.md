# Decision 0003: Portfolio repo `n8n-genai-playbook`, local models via Ollama

**Date:** 2026-12-29

## Context
The user wants the repo on GitHub as evidence of n8n experience. The user will not have Claude API
access for the GenAI part, so the AI workflows need another model provider.

## Decisions
| Fork | Options offered | **Chosen** | Why |
|------|-----------------|-----------|-----|
| Repo name | `n8n-genai-playbook` / `n8n-production-patterns` / `n8n-ai-workflows` | **`n8n-genai-playbook`** (user's pick, Claude's recommendation) | Matches the goal. The local folder was renamed from `n8n_exploration` to match, and `docker-compose.yml` sets the same project name, so it no longer depends on the folder. |
| Visibility | Public now / private now, public later | **Private first, public once an AI workflow exists** (Claude's recommendation) | Two workflows on fake data show basics, not GenAI deployment. |
| Layout | Flat / grouped | `workflows/` flat (the export script clears and refills it), `docs/workflows/` one page per workflow, learning material in `docs/learning/`, kept local (git-ignored) | A reviewer reads the README and one workflow page; design choices are stated there instead of left in JSON. |
| Model provider | A: Ollama local / B: hosted free tier (Gemini, Groq, OpenRouter) / C: paid API (OpenAI, Mistral) | **A: Ollama** (user's pick, Claude's recommendation) | No provider API keys, no cost, and everything runs in one compose stack. A reviewer can reproduce it after one model download and the credential setup described in the README. B stays the fallback: swap only the chat model sub-node. |

## Constraints to keep in mind
- Machine: 16 cores, 13 GB RAM in WSL, no GPU visible to WSL. CPU-only inference: an 8B model
  works but replies take seconds to tens of seconds; small models are less reliable at tool calling.
- One model is a 2 to 5 GB download and takes that much RAM while loaded, next to n8n and Postgres.

## Consequences
- Lesson 1 adds an `ollama` service to `docker-compose.yml` and uses n8n's Ollama Chat Model
  sub-node. Before writing the steps: verify the current Ollama image, how n8n reaches it inside
  Compose, and which small models handle tool calling, against n8n 2.48.7.
- Decision 0001's assumption that the user supplies an Anthropic key no longer holds.

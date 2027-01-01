# Decision 0004: First AI workflow, model and memory

**Date:** 2026-12-30 (workflow, model), 2027-01-01 (memory)

## Context
Ollama was chosen as the model provider in [0003](0003-portfolio-repo-and-ollama.md). Open questions
were what to build first, which model to run on a laptop CPU, and how to handle follow-up questions.

## Decisions
| Fork | Options offered | **Chosen** | Why |
|------|-----------------|-----------|-----|
| First AI workflow | A: one model call with structured output / B: AI agent with one tool | **B** (user's pick; Claude recommended A) | Matches the roadmap and reuses User Routing as the tool, so every answer can be checked against the endpoint. The argument for A was that small models are less reliable at calling tools. |
| Model | `granite4.1:3b` / `qwen3.5:4b` / `qwen3:8b` | **`granite4.1:3b`** (Claude's recommendation) | Smallest download (2.1 GB), supports tools, and has no thinking mode that would slow it down on a CPU. No independent test of it was found. |
| Memory | None / Simple Memory / Postgres Chat Memory | **Simple Memory** (the user asked for memory; the type was Claude's recommendation) | No setup, and it shows whether a small model can handle follow-ups at all. Moving to Postgres later means replacing one node. |

## What testing by hand showed
- **Speed:** 8.9 tokens per second on a 16-core CPU. A question takes about 5 seconds, or about 11
  when the model has to be loaded first.
- **A wrong tool setup gave confident wrong answers.** Extra text in a tool parameter made User Routing
  return an empty list, and the agent reported that there were no business customers. User Routing
  now answers invalid input with `400`.
- **Without memory, a follow-up did not fail.** "Give me their names" was answered for all ten users
  instead of the seven that were asked about before.

## Consequences
- Conversations are lost when n8n restarts or after an hour without use.
- The agent has not been evaluated with a test set, so its reliability is unknown.
- The model choice is provisional: it has not been compared with another model on the same questions.

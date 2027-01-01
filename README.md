# n8n GenAI Playbook

Patterns for running n8n workflows the way a production service runs: authenticated endpoints,
explicit error handling, a real database, versioned workflow files. The goal is deploying generative
AI solutions with n8n, with the model running locally through Ollama, so no AI provider account or
API key is needed.

> **Status:** production foundations are done, and the first AI workflow runs: an agent on a small
> local model that answers questions through an existing endpoint. See [Roadmap](#roadmap).

## What is in here

| Workflow | What it shows |
|---|---|
| [User Routing](docs/workflows/user_routing.md) | Webhook endpoint with header auth, query-parameter filtering, branching and merging, a clean `502` when the upstream API fails, retries |
| [Ask Users](docs/workflows/ask_users.md) | AI agent on a local model (Ollama) that answers questions by calling User Routing as its tool, with memory for follow-up questions |
| [Error Handler](docs/workflows/error_handler.md) | Central error workflow that every production workflow reports failures to |

## Architecture

```
                      ┌──────────────────────── docker compose ────────────────────────┐
  caller (curl, app)  │                                                                │
  ── X-API-Key ─────▶ │  n8n 2.48.7 (pinned) ──── Postgres 17 (workflows, credentials, │
  ◀── JSON ────────── │      │                     execution history)                  │
                      │      │ on failure                                              │
                      │      ▼                                                         │
                      │  Error Handler workflow                                        │
                      │                                                                │
                      │  Ollama 0.40.26 (CPU): granite4.1:3b for the AI workflows      │
                      └────────────────────────────────────────────────────────────────┘
  workflows/*.json  ◀── scripts/export-workflows.sh ── (versioned in git)
```

## Run it

Requirements: Docker with Compose, `jq` (for the export script).

```bash
# 1. secrets (never committed)
cat > .env <<EOF
POSTGRES_PASSWORD=$(openssl rand -hex 24)
N8N_ENCRYPTION_KEY=$(openssl rand -hex 32)
EOF
chmod 600 .env          # back up N8N_ENCRYPTION_KEY: without it, stored credentials are unreadable

# 2. start
docker compose up -d    # n8n on http://localhost:5678, create the owner account

# 3. download the model (about 2 GB, only once)
docker compose exec ollama ollama pull granite4.1:3b

# 4. load the workflows
docker compose exec n8n n8n import:workflow --separate --input=/workflows/
```

Then in the n8n editor:

1. **Error Handler:** publish it first (n8n skips an unpublished error workflow).
2. **User Routing:** create a Header Auth credential (name `X-API-Key`, value: a key you generate)
   on the Webhook node, check that the Error Workflow setting points to Error Handler, and publish.
3. **Ask Users:** select the same Header Auth credential on the Webhook and GET Users nodes, create
   an Ollama credential with the base URL `http://ollama:11434`, check the Error Workflow setting,
   and publish.

```bash
export N8N_HOOK_KEY=...   # the value of the Header Auth credential
curl -s -H "X-API-Key: $N8N_HOOK_KEY" "http://localhost:5678/webhook/users?min_id=2&max_id=5"
curl -s -X POST -H "X-API-Key: $N8N_HOOK_KEY" -H "Content-Type: application/json" \
  -d '{"question": "Which users with IDs from 1 to 7 are business customers?"}' \
  "http://localhost:5678/webhook/ask"
```

## Working with workflow files

The n8n editor is where workflows are built; `workflows/` is where they are versioned. After a change:
publish in the editor, run `./scripts/export-workflows.sh`, commit. The script writes one file per
workflow named after the workflow (`user_routing.json`) instead of n8n's internal ID, and refuses to
overwrite anything if the export comes back empty.

Git sync and dev/prod environments are paid n8n features; this repo does the same job with the CLI
export and git, which works on the free self-hosted edition.

## Repository layout

| Path | Contents |
|---|---|
| `docker-compose.yml` | n8n + Postgres + Ollama, pinned versions, secrets read from `.env` |
| `workflows/` | Exported workflow JSON, one file per workflow |
| `scripts/` | Export script |
| `docs/workflows/` | One page per workflow: purpose, flow, how to call it, design choices |
| `docs/decisions/` | Decision records: options considered and why one was picked |

## Roadmap

- [x] First workflow: webhook, filtering, branching, merging
- [x] Header auth on the webhook, central error workflow
- [x] Postgres instead of SQLite, own encryption key, pinned n8n version
- [x] HTTP error branch with a clean `502` response, retries
- [x] Workflow export script and git versioning
- [x] Ollama in the compose stack, first AI Agent workflow behind the existing auth
- [x] `400` for invalid input in User Routing, so a wrong tool call is not mistaken for "no results"
- [x] Conversation memory for the agent, one conversation per `session_id`
- [ ] Memory in Postgres, so conversations survive a restart
- [ ] Output evaluation and cost/latency tracking for AI workflows
- [ ] Hosting beyond localhost (reverse proxy, HTTPS, `WEBHOOK_URL`)

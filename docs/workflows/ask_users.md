# Ask Users

File: [`workflows/ask_users.json`](../../workflows/ask_users.json)

An authenticated endpoint that answers questions about users in plain language. An AI agent on a
small local model decides which ID range it needs, calls the existing
[User Routing](user_routing.md) endpoint as its tool, and answers from the result.

## Flow

```
Webhook (POST /webhook/ask, Header Auth)
  → AI Agent (max 3 iterations) → Respond to Webhook (200, {"answer": "..."})
      ├─ model:  Ollama Chat Model (granite4.1:3b, temperature 0)
      ├─ memory: Simple Memory (one conversation per session_id)
      └─ tool:   GET Users → http://n8n:5678/webhook/users?min_id=..&max_id=..
Workflow setting: Error Workflow = Error Handler
```

## Calling it

```bash
curl -s -X POST -H "X-API-Key: $N8N_HOOK_KEY" -H "Content-Type: application/json" \
  -d '{"question": "Which users with IDs from 1 to 7 are business customers?"}' \
  "http://localhost:5678/webhook/ask"
# {"answer":"Users 1 and 7 are business customers."}
```

| Body field | Required | Meaning |
|---|---|---|
| `question` | yes | The question in plain language |
| `session_id` | no | Send the same value with each question to continue a conversation |

A follow-up needs the same `session_id` as the question before it:

```bash
SESSION=$(uuidgen)
for q in "Which users with IDs from 1 to 7 are business customers?" "Give me their names"; do
  curl -s -X POST -H "X-API-Key: $N8N_HOOK_KEY" -H "Content-Type: application/json" \
    -d "{\"session_id\": \"$SESSION\", \"question\": \"$q\"}" "http://localhost:5678/webhook/ask"
  echo
done
```

On a 16-core laptop CPU without a GPU, a single question took about 5 seconds, and about 11 seconds
when the model first had to be loaded into memory.

## Design choices

- **The model runs locally.** Ollama is a service in the same compose stack, so no API key is
  needed. n8n treats the model as a separate node, so moving to a hosted model means replacing that
  one node.
- **The agent reuses an existing endpoint.** The tool is a normal HTTP call to User Routing. Auth,
  filtering and the segment rule stay in one place, and every answer can be checked against what
  the endpoint returns.
- **The model only fills in two numbers.** `$fromAI()` exposes `min_id` and `max_id` with a type
  and a default. The URL and the credential are fixed, so the model cannot change them.
- **The same input should give the same answer.** Temperature is 0, and the number of iterations
  is limited so a confused model cannot loop for minutes on a CPU.
- **Callers opt in to memory.** A `session_id` continues a conversation. Without one, the memory key
  falls back to the execution ID, so the call stands alone and callers cannot end up in a shared
  conversation by accident.
- **Follow-ups can skip the tool.** n8n stores the tool results with the conversation, so the model
  can answer from data it has already fetched.
- **Ollama is not reachable from outside the stack.** It has no authentication of its own, so it
  has no port on the host. Callers go through the webhook, which checks the key.

## Known limits

- **Memory is temporary.** Simple Memory keeps conversations in the n8n process: they are gone after a
  restart or an hour without use. Postgres Chat Memory would keep them, and would need a rule for
  deleting them.
- **A `session_id` is not access control.** Anyone with the API key who knows an ID can continue that
  conversation, so real callers should use random IDs.
- **A follow-up without its `session_id` does not fail.** The model guesses what "their" means and
  answers a different question.
- **The input is not validated.** A request without a `question` is not refused with a `400`, and what
  happens then has not been tested.
- **Tool errors are untested.** User Routing refuses invalid values with `400`, but how the agent
  reports that to the caller has not been checked.
- **No clean error response yet.** If the model is unavailable, there is no separate branch that
  answers the caller, unlike the `502` in User Routing.
- **Not evaluated.** It was checked by hand with a few questions, not with a test set.

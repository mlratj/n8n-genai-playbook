# Ask Users

File: [`workflows/ask_users.json`](../../workflows/ask_users.json)

An authenticated endpoint that answers questions about users in plain language. An AI agent on a
small local model decides which ID range it needs, calls the existing
[User Routing](user_routing.md) endpoint as its tool, and answers from the result.

## Flow

```
Webhook (POST /webhook/ask, Header Auth)
  → AI Agent (max 3 iterations) → Respond to Webhook (200, {"answer": "..."})
      ├─ model: Ollama Chat Model (granite4.1:3b, temperature 0)
      └─ tool:  GET Users → http://n8n:5678/webhook/users?min_id=..&max_id=..
Workflow setting: Error Workflow = Error Handler
```

## Calling it

```bash
curl -s -X POST -H "X-API-Key: $N8N_HOOK_KEY" -H "Content-Type: application/json" \
  -d '{"question": "Which users with IDs from 1 to 7 are business customers?"}' \
  "http://localhost:5678/webhook/ask"
# {"answer":"Users 1 and 7 are business customers."}
```

On a 16-core laptop CPU without a GPU, this took about 5 seconds, and about 11 seconds when the
model first had to be loaded into memory.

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
- **Ollama is not reachable from outside the stack.** It has no authentication of its own, so it
  has no port on the host. Callers go through the webhook, which checks the key.

## Known limits

- **No memory.** Every call starts from zero. "Give me their names" as a follow-up does not fail:
  the model guesses what "their" means and answers a different question. Callers have to send
  complete questions.
- **A wrong tool call can look like a real answer.** User Routing returns an empty list for a value
  that is not a number, and the agent then reports that nobody matched.
- **No clean error response yet.** If the model is unavailable, there is no separate branch that
  answers the caller, unlike the `502` in User Routing.
- **Not evaluated.** It was checked by hand with a few questions, not with a test set.

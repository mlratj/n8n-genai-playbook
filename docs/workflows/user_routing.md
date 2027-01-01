# User Routing

File: [`workflows/user_routing.json`](../../workflows/user_routing.json)

An authenticated HTTP endpoint that fetches users from an upstream API
([JSONPlaceholder](https://jsonplaceholder.typicode.com/users), a public test API), filters them by
an ID range the caller passes in, tags each user with a segment and returns the result as JSON.
The data is fake; the point is the shape of a small, production-style endpoint.

## Flow

```
Webhook (GET /webhook/users, Header Auth)
  → Invalid input? ── true → Respond 400 (JSON error)
  → HTTP Request (upstream users, retry on fail)
      ├─ success → Edit Fields (clean schema) → Filter (min_id..max_id)
      │              → Any Users? (did any user match)
      │                  ├─ false → Empty Array (200, empty list)
      │                  └─ true  → If (email ends with .biz)
      │                      ├─ true  → Business Segment ─┐
      │                      └─ false → Other Segment ────┴→ Merge → Respond to Webhook (200, all items)
      └─ error   → User Source not Available (502, JSON error) → Stop and Error
Workflow setting: Error Workflow = Error Handler
```

## Calling it

```bash
# no key: refused before the workflow starts
curl -s -i "http://localhost:5678/webhook/users" | head -1                 # HTTP/1.1 403 Forbidden

# with key and an ID range
curl -s -H "X-API-Key: $N8N_HOOK_KEY" "http://localhost:5678/webhook/users?min_id=2&max_id=5"
```

| Query parameter | Default | Meaning |
|---|---|---|
| `min_id` | 1 | Lowest user ID to return |
| `max_id` | 999999 | Highest user ID to return |

Both accept whole numbers only. Anything else, including an empty value, returns `400`.

## Design choices

- **Auth happens before the workflow runs.** Header Auth rejects a call without the right
  `X-API-Key` with `403`, and no execution is created. Once a workflow calls a paid or slow model,
  rejected calls cost nothing.
- **The key lives in n8n's credential store, not in the workflow.** The exported JSON holds the
  credential's ID and name, never the value, so the file is safe to commit.
- **Invalid input is refused before the upstream call.** Without this check, `min_id=abc` returned
  `200` and an empty list, the same as "no user matched". That is how an AI agent with a badly
  configured tool came to report, confidently and wrongly, that there were no business customers.
  The run does not count as failed, because the mistake is the caller's: the Error Handler stays quiet.
- **Query parameters are converted with `Number()` and given defaults with `??`.** Query
  parameters always arrive as strings; comparing `"12"` with `9` as strings gives wrong results.
- **Filtering happens in n8n because this API cannot filter.** With a real API, push the filter
  into the request so only matching rows come back.
- **No match returns `[]`, not an empty body.** When Filter drops every user, n8n runs none of the
  nodes after it, so the caller would get `200` with nothing to parse. Always Output Data on Filter
  passes one empty item on, and `Any Users?` sends it to a response with an empty list. The setting
  belongs on Filter only: on `Any Users?` it would also start the branch for real users.
- **Upstream failures get a clean answer and still raise an alert.** The HTTP Request retries
  short outages, then sends errors to a separate branch. That branch returns a `502` with a JSON
  body the caller can handle, and then a Stop and Error node marks the run as failed again. Without
  that last node, "Continue (using error output)" counts the run as a success and the Error Handler
  never fires.
- **Both segments return the same fields:** `id`, `internal_id`, `email`, `segment` and
  `customer_username`. The last one is taken from `name` for business users and from `username`
  for everyone else. Each segment node sets it, so the `.biz` rule exists only in the If node.
- **Production runs the published version.** Editing a live workflow changes only a draft until it
  is published, so a half-finished edit cannot break callers.

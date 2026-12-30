# Error Handler

File: [`workflows/error_handler.json`](../../workflows/error_handler.json)

A central error workflow. n8n starts it automatically whenever a production run of another
workflow fails, provided that workflow's settings name it as its Error Workflow.

## Flow

```
Error Trigger → Edit Fields (workflow name, last node, error, execution URL)
```

## Design choices

- **One handler for all workflows.** Each workflow points to it in ⋯ → Settings → Error Workflow.
  The setting is per workflow: a new workflow has no error handling until it is set.
- **It has to be published.** n8n skips an unpublished error workflow, and only the container log
  says so ("is not active and cannot be executed").
- **Only production runs trigger it.** Failures in the editor or on the test URL are visible on
  the canvas already, so the handler stays silent for those.
- **It extracts the fields an on-call person needs:** which workflow failed, at which node, the
  error, and a link to the failed execution, where the node inputs and outputs can be inspected.

## Known gaps

- The alert goes nowhere yet. In real use, the Edit Fields node is followed by a Slack, email or
  ticketing node.

# Architecture

Tazaar separates commercial API operations from private GPU orchestration.

## Responsibility Boundaries

```text
Public customers
  -> Caddy / CDN / WAF
  -> New API
  -> GPUStack
  -> inference workers
  -> GPU nodes
```

## New API Owns

- Public OpenAI-compatible API endpoint.
- Customer accounts and API keys.
- Quota, balance, model access groups, and rate limits.
- Channel routing, retry, fallback, and model aliases.
- Customer-visible usage and billing records.

## GPUStack Owns

- Private GPU inventory.
- Model deployment and lifecycle.
- Internal OpenAI-compatible inference endpoints.
- GPU placement, replicas, load balancing, and utilization visibility.
- Internal service API keys.

## Tazaar Owns

- Infrastructure composition.
- Production conventions for connecting New API and GPUStack.
- Usage export normalization.
- Cost, revenue, and margin reporting.
- Monitoring and alerting standards.
- Operational runbooks and compliance checklists.

## Request Flow

1. Customer sends a request to `https://api.example.com/v1/chat/completions`.
2. Caddy terminates HTTPS and forwards to New API.
3. New API authenticates the customer key, checks quota and model access, then routes to the configured GPUStack channel.
4. GPUStack forwards to the selected model worker.
5. The inference worker streams or returns the response.
6. Usage fields are recorded by New API and reconciled against GPUStack or worker logs.
7. Usage events are exported to ClickHouse or CSV for margin analysis.

## Model Naming

Keep three names explicit:

| Layer | Example | Purpose |
| --- | --- | --- |
| Customer-facing model | `tazaar-qwen-32b` | Stable product name in public docs and invoices. |
| New API model alias | `tazaar-qwen-32b` | Route and pricing target. |
| GPUStack served name | `qwen2.5-32b-instruct` | Internal deployment name. |

Do not change customer-facing names when swapping the backend deployment. Change routing instead.

## Network Boundary

Only the public gateway should be internet-facing.

```text
Internet
  -> Caddy :443
  -> New API :3000
  -> GPUStack :80 or :443 private only
  -> GPU workers private only
```

GPUStack admin UI and worker endpoints should be reachable only through VPN, private network, or controlled bastion access.

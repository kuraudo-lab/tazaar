# MVP Roadmap

## Phase 0: Lab Proof

- Deploy GPUStack on a private host.
- Add one GPU node.
- Deploy one model with an OpenAI-compatible served name.
- Test direct GPUStack `/v1/chat/completions` with `curl`.
- Record prompt, completion, and total token fields for streaming and non-streaming requests.

Exit criteria:

- One model responds reliably.
- Token usage is visible and consistent.
- GPU metrics are available.

## Phase 1: Gateway

- Deploy New API with SQLite and Redis.
- Register GPUStack as an OpenAI-compatible channel.
- Create a customer API key.
- Expose New API through Caddy with HTTPS.
- Keep GPUStack private.

Exit criteria:

- Customer key can call `https://api.example.com/v1/chat/completions`.
- New API logs usage by key and model.
- GPUStack is not publicly reachable.

## Phase 2: Measurement

- Export request usage into ClickHouse or CSV.
- Add Prometheus, Grafana, and DCGM Exporter.
- Build dashboards for latency, errors, QPS, tokens/s, GPU utilization, and memory.
- Run `scripts/cost_report.py` daily.

Exit criteria:

- Daily report shows revenue, estimated cost, margin, and margin rate by customer and model.
- Alerting exists for errors, high spend, and low GPU utilization.

## Phase 3: Trusted Beta

- Invite a small number of known customers.
- Disable open registration.
- Assign model access groups and spend limits.
- Add abnormal usage alerts.
- Review request logs and content safety requirements.

Exit criteria:

- Beta customers can use the service without manual intervention.
- Cost and revenue reconcile within an acceptable error range.
- Abuse handling and customer suspension are tested.

## Phase 4: Commercial Hardening

- Add payment or contract invoicing workflow.
- Add customer-facing usage reports.
- Add backup channels or fallback model pools.
- Add change management for model upgrades.
- Complete compliance review for target markets.

Exit criteria:

- A customer can be onboarded, limited, billed, monitored, and suspended through documented operations.

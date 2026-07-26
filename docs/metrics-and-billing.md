# Metrics and Billing

The commercial system is only useful if request usage, GPU cost, and customer price can be reconciled.

## Required Usage Fields

Every request event should include:

| Field | Description |
| --- | --- |
| `timestamp` | Request completion time. |
| `request_id` | Stable request identifier across gateway and worker logs. |
| `customer_id` | Internal customer or account id. |
| `api_key_id` | API key id, not the raw key. |
| `model` | Customer-facing model name. |
| `backend_model` | GPUStack served model name. |
| `stream` | Whether the request used streaming. |
| `prompt_tokens` | Billed input tokens. |
| `completion_tokens` | Billed output tokens. |
| `total_tokens` | Input plus output tokens. |
| `status_code` | Final HTTP status code. |
| `error_code` | Gateway or backend error classification. |
| `ttft_ms` | Time to first token. |
| `latency_ms` | Total request latency. |
| `gpu_cluster` | GPUStack cluster or pool. |
| `channel` | New API channel id or name. |

## Core Metrics

Track at least:

- QPS and RPM by model and customer.
- TPM and output tokens per minute by model.
- TTFT and TPOT p50/p95/p99.
- Error rate by gateway, channel, and backend.
- GPU utilization, memory utilization, power draw, and temperature.
- Tokens per GPU-hour by model.
- Idle GPU-hours by cluster and model pool.
- Streaming usage accuracy.

## Margin Formula

Revenue:

```text
revenue = prompt_tokens / 1_000_000 * input_price_per_1m
        + completion_tokens / 1_000_000 * output_price_per_1m
```

Estimated cost:

```text
cost = total_tokens / measured_tokens_per_gpu_hour * gpu_hourly_cost
```

Gross margin:

```text
gross_margin = revenue - cost
gross_margin_rate = gross_margin / revenue
```

This estimate must be calibrated with real GPUStack and worker metrics. Long context, low concurrency, cache pressure, retries, failed requests, and idle time can make token-only estimates too optimistic.

## Pricing Rules

Use separate prices for:

- Input tokens.
- Output tokens.
- Long-context requests.
- Priority queues.
- Dedicated or private deployments.
- Batch or discounted committed usage.

Do not publish broad token prices until measured tokens per GPU-hour is available for each model and hardware type.

## Reconciliation Checklist

Before charging real customers:

- Verify non-streaming `usage` fields from GPUStack through New API.
- Verify streaming usage fields are present and accurate.
- Compare New API usage, GPUStack usage, and worker logs for the same request ids.
- Confirm failed requests are not incorrectly charged.
- Confirm retries do not double-charge.
- Confirm model aliases map to the intended pricing rows.
- Run at least 24 hours of synthetic traffic before beta customers.

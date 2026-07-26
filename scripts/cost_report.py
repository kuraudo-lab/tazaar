#!/usr/bin/env python3
"""Generate a simple token revenue and GPU cost report from usage events."""

import argparse
import csv
import json
from collections import defaultdict
from pathlib import Path


class Rollup:
    def __init__(self):
        self.requests = 0
        self.prompt_tokens = 0
        self.completion_tokens = 0
        self.total_tokens = 0
        self.revenue = 0.0
        self.cost = 0.0

    @property
    def margin(self):
        return self.revenue - self.cost

    @property
    def margin_rate(self):
        if self.revenue == 0:
            return 0.0
        return self.margin / self.revenue


def money(value, currency):
    return f"{currency} {value:,.2f}"


def load_pricing(path):
    with path.open() as file:
        payload = json.load(file)
    return payload.get("currency", "CNY"), payload["models"]


def read_int(row, key):
    value = row.get(key, "").strip()
    return int(value) if value else 0


def add_usage(rollup, row, model_pricing):
    prompt_tokens = read_int(row, "prompt_tokens")
    completion_tokens = read_int(row, "completion_tokens")
    total_tokens = read_int(row, "total_tokens") or prompt_tokens + completion_tokens

    input_price = model_pricing["input_price_per_1m"]
    output_price = model_pricing["output_price_per_1m"]
    gpu_hourly_cost = model_pricing["gpu_hourly_cost"]
    tokens_per_gpu_hour = model_pricing["measured_tokens_per_gpu_hour"]

    rollup.requests += 1
    rollup.prompt_tokens += prompt_tokens
    rollup.completion_tokens += completion_tokens
    rollup.total_tokens += total_tokens
    rollup.revenue += prompt_tokens / 1_000_000 * input_price
    rollup.revenue += completion_tokens / 1_000_000 * output_price
    rollup.cost += total_tokens / tokens_per_gpu_hour * gpu_hourly_cost


def print_table(title, rows, currency):
    print(f"\n{title}")
    print("-" * len(title))
    print(
        "name,requests,prompt_tokens,completion_tokens,total_tokens,"
        "revenue,cost,margin,margin_rate"
    )
    for name, rollup in rows:
        print(
            f"{name},{rollup.requests},{rollup.prompt_tokens},"
            f"{rollup.completion_tokens},{rollup.total_tokens},"
            f"{money(rollup.revenue, currency)},{money(rollup.cost, currency)},"
            f"{money(rollup.margin, currency)},{rollup.margin_rate:.2%}"
        )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--pricing", required=True, type=Path)
    parser.add_argument("--usage", required=True, type=Path)
    args = parser.parse_args()

    currency, pricing = load_pricing(args.pricing)
    by_customer_model = defaultdict(Rollup)
    by_model = defaultdict(Rollup)

    with args.usage.open(newline="") as file:
        reader = csv.DictReader(file)
        for row in reader:
            model = row["model"]
            if model not in pricing:
                raise SystemExit(f"Missing pricing for model: {model}")

            model_pricing = pricing[model]
            customer_key = (row["customer_id"], model)
            add_usage(by_customer_model[customer_key], row, model_pricing)
            add_usage(by_model[model], row, model_pricing)

    customer_rows = [
        (f"{customer}/{model}", rollup)
        for (customer, model), rollup in sorted(by_customer_model.items())
    ]
    model_rows = sorted(by_model.items())

    print_table("By customer and model", customer_rows, currency)
    print_table("By model", model_rows, currency)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

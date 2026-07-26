# Minikube Deployment

This local deployment uses SQLite for New API to keep the local Minikube stack lightweight.

## Start Minikube

```bash
make start
```

## Deploy

```bash
make deploy
make wait
```

## Open Services

```bash
make port-forward
```

This command stays in the foreground. Press `Ctrl-C` to stop forwarding.

Then open:

```text
New API:    http://localhost:13000
Prometheus: http://localhost:19090
```

Stop the local forwards:

```bash
make stop-port-forward
```

`make stop-port-forward` is only needed for forwards started with `make port-forward-bg`. Foreground forwards stop with `Ctrl-C`.

Delete the local workload:

```bash
make down
```

Stop Minikube after deleting the workload:

```bash
make delete
```

Stop Minikube while keeping the workload data for the next start:

```bash
make stop
```

Prometheus scrapes New API through the in-cluster service name:

```text
blackbox-exporter:9115/probe?target=http://new-api:3000/
```

The current New API image returns the web app HTML from `/metrics`, not Prometheus exposition text. The Minikube setup therefore monitors New API availability through Blackbox Exporter and exposes `probe_success` and `probe_duration_seconds`.

If the target is down, check that the New API pod is ready before debugging Prometheus:

```bash
kubectl -n tazaar get pods
kubectl -n tazaar logs deploy/new-api --tail=100
```

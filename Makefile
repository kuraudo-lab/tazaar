SHELL := /bin/bash

NAMESPACE ?= tazaar
KUSTOMIZE_DIR ?= infra/k8s/minikube
MINIKUBE_CPUS ?= 4
MINIKUBE_MEMORY ?= 6144
NEW_API_LOCAL_PORT ?= 13000
PROMETHEUS_LOCAL_PORT ?= 19090
RUN_DIR := .run
TF_GPUSTACK_DIR ?= infra/terraform/digitalocean-gpustack

.PHONY: help start stop deploy wait up dev status port-forward port-forward-bg stop-port-forward restart-port-forward logs logs-new-api logs-prometheus probe down delete tf-gpustack-init tf-gpustack-plan tf-gpustack-apply tf-gpustack-destroy

help:
	@echo "Targets:"
	@echo "  make start               Start minikube"
	@echo "  make stop                Stop port-forwarding and minikube"
	@echo "  make deploy              Apply Kubernetes manifests"
	@echo "  make wait                Wait for all deployments"
	@echo "  make up                  Start minikube, deploy, and wait"
	@echo "  make dev                 Run up, then keep port-forwarding in the foreground"
	@echo "  make status              Show minikube and tazaar resource status"
	@echo "  make port-forward        Forward New API and Prometheus in the foreground"
	@echo "  make port-forward-bg     Start background port-forward processes"
	@echo "  make stop-port-forward   Stop background port-forward processes from port-forward-bg"
	@echo "  make restart-port-forward Restart port-forward processes"
	@echo "  make logs-new-api        Tail New API logs"
	@echo "  make logs-prometheus     Tail Prometheus logs"
	@echo "  make probe               Query Prometheus probe_success for New API"
	@echo "  make down                Delete tazaar namespace resources"
	@echo "  make delete              Delete tazaar resources and stop minikube"
	@echo "  make tf-gpustack-init    Initialize the DigitalOcean GPUStack Terraform stack"
	@echo "  make tf-gpustack-plan    Plan the DigitalOcean GPUStack Terraform stack"
	@echo "  make tf-gpustack-apply   Apply the DigitalOcean GPUStack Terraform stack"
	@echo "  make tf-gpustack-destroy Destroy the DigitalOcean GPUStack Terraform stack"

start:
	minikube start --cpus=$(MINIKUBE_CPUS) --memory=$(MINIKUBE_MEMORY)

stop: stop-port-forward
	minikube stop

deploy:
	kubectl apply -k $(KUSTOMIZE_DIR)

wait:
	kubectl -n $(NAMESPACE) rollout status deploy/redis
	kubectl -n $(NAMESPACE) rollout status deploy/new-api
	kubectl -n $(NAMESPACE) rollout status deploy/blackbox-exporter
	kubectl -n $(NAMESPACE) rollout status deploy/prometheus

up: start deploy wait

dev: up port-forward

status:
	- minikube status
	- kubectl -n $(NAMESPACE) get pods,svc,pvc

port-forward:
	@echo "New API:    http://localhost:$(NEW_API_LOCAL_PORT)"
	@echo "Prometheus: http://localhost:$(PROMETHEUS_LOCAL_PORT)"
	@echo "Press Ctrl-C to stop port forwarding."
	@trap 'kill 0' INT TERM EXIT; \
		kubectl -n $(NAMESPACE) port-forward --address 127.0.0.1 svc/new-api $(NEW_API_LOCAL_PORT):3000 & \
		kubectl -n $(NAMESPACE) port-forward --address 127.0.0.1 svc/prometheus $(PROMETHEUS_LOCAL_PORT):9090 & \
		wait

port-forward-bg: stop-port-forward
	@mkdir -p $(RUN_DIR)
	@nohup kubectl -n $(NAMESPACE) port-forward --address 127.0.0.1 svc/new-api $(NEW_API_LOCAL_PORT):3000 >$(RUN_DIR)/new-api.port-forward.log 2>&1 < /dev/null & echo $$! >$(RUN_DIR)/new-api.port-forward.pid
	@nohup kubectl -n $(NAMESPACE) port-forward --address 127.0.0.1 svc/prometheus $(PROMETHEUS_LOCAL_PORT):9090 >$(RUN_DIR)/prometheus.port-forward.log 2>&1 < /dev/null & echo $$! >$(RUN_DIR)/prometheus.port-forward.pid
	@for i in {1..20}; do curl -fsS http://127.0.0.1:$(NEW_API_LOCAL_PORT)/ >/dev/null 2>&1 && break; sleep 0.5; done
	@curl -fsS http://127.0.0.1:$(NEW_API_LOCAL_PORT)/ >/dev/null 2>&1 || (echo "New API port-forward failed:"; cat $(RUN_DIR)/new-api.port-forward.log; exit 1)
	@for i in {1..20}; do curl -fsS http://127.0.0.1:$(PROMETHEUS_LOCAL_PORT)/-/ready >/dev/null 2>&1 && break; sleep 0.5; done
	@curl -fsS http://127.0.0.1:$(PROMETHEUS_LOCAL_PORT)/-/ready >/dev/null 2>&1 || (echo "Prometheus port-forward failed:"; cat $(RUN_DIR)/prometheus.port-forward.log; exit 1)
	@echo "New API:    http://localhost:$(NEW_API_LOCAL_PORT)"
	@echo "Prometheus: http://localhost:$(PROMETHEUS_LOCAL_PORT)"

stop-port-forward:
	@if [ -f $(RUN_DIR)/new-api.port-forward.pid ]; then kill "$$(cat $(RUN_DIR)/new-api.port-forward.pid)" 2>/dev/null || true; rm -f $(RUN_DIR)/new-api.port-forward.pid; fi
	@if [ -f $(RUN_DIR)/prometheus.port-forward.pid ]; then kill "$$(cat $(RUN_DIR)/prometheus.port-forward.pid)" 2>/dev/null || true; rm -f $(RUN_DIR)/prometheus.port-forward.pid; fi

restart-port-forward: stop-port-forward port-forward-bg

logs: logs-new-api

logs-new-api:
	kubectl -n $(NAMESPACE) logs deploy/new-api --tail=100 -f

logs-prometheus:
	kubectl -n $(NAMESPACE) logs deploy/prometheus --tail=100 -f

probe:
	curl -s "http://127.0.0.1:$(PROMETHEUS_LOCAL_PORT)/api/v1/query?query=probe_success%7Bjob%3D%22new-api%22%7D"
	@echo

down: stop-port-forward
	kubectl delete namespace $(NAMESPACE) --ignore-not-found=true

delete: down
	minikube stop

tf-gpustack-init:
	terraform -chdir=$(TF_GPUSTACK_DIR) init

tf-gpustack-plan:
	terraform -chdir=$(TF_GPUSTACK_DIR) plan

tf-gpustack-apply:
	terraform -chdir=$(TF_GPUSTACK_DIR) apply

tf-gpustack-destroy:
	terraform -chdir=$(TF_GPUSTACK_DIR) destroy

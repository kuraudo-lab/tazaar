# DigitalOcean GPUStack Terraform

This Terraform stack creates:

- one CPU Droplet running the GPUStack server;
- one NVIDIA GPU Droplet running a GPUStack worker;
- one private VPC for server-worker traffic;
- DigitalOcean Cloud Firewalls that expose SSH and the GPUStack UI only to `admin_cidrs`.

The server and worker run `gpustack/gpustack` with Docker through cloud-init. Terraform generates the GPUStack admin password and worker registration token unless you provide fixed values.

## Prerequisites

- Terraform 1.6 or newer.
- A DigitalOcean API token with permission to create VPCs, Droplets, GPU Droplets, and Firewalls.
- At least one SSH key already registered in DigitalOcean.
- GPU Droplet quota and availability for your selected `region` and `gpu_worker_size`.

DigitalOcean documents the NVIDIA AI/ML-ready image slug for single NVIDIA GPU Droplets as `gpu-h100x1-base`; it includes NVIDIA drivers and the NVIDIA Container Toolkit. GPU size availability changes by region and account, so confirm the current size slug before applying:

```bash
doctl compute size list --format Slug,Description,PriceHourly,Regions
```

## Configure

```bash
cd infra/terraform/digitalocean-gpustack
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars`:

```hcl
ssh_keys = ["12345678"]
admin_cidrs = ["203.0.113.10/32"]
region = "tor1"
gpu_worker_size = "gpu-4000adax1-20gb"
```

Set your token outside the repo:

```bash
export TF_VAR_digitalocean_token="dop_v1_..."
```

## Deploy

```bash
terraform init
terraform plan
terraform apply
```

After apply, open the UI URL from Terraform output and log in with:

```bash
terraform output gpustack_ui_url
terraform output gpustack_admin_username
terraform output -raw gpustack_admin_password
```

The worker should appear on GPUStack's Workers page after cloud-init finishes. To inspect startup logs:

```bash
ssh root@$(terraform output -raw server_public_ip) docker logs gpustack-server
ssh root@$(terraform output -raw worker_public_ip) docker logs gpustack-worker
```

## Cost Controls

GPU Droplets continue billing while powered off because the hardware reservation remains allocated. Destroy the stack when done:

```bash
terraform destroy
```

Current DigitalOcean on-demand pricing, as of July 2026, lists RTX 4000 Ada at $0.76/GPU/hour, L40S and RTX 6000 Ada at $1.57/GPU/hour, and H100 at $3.39/GPU/hour. Use the live DigitalOcean size list and pricing page before long-running tests.

## Security Notes

- Treat `terraform.tfstate` as secret material. It contains the generated GPUStack admin password and worker token.
- Do not set `admin_cidrs = ["0.0.0.0/0"]` except for a short throwaway test.
- This is a lab stack, not a production hardening baseline. Add TLS, backups, observability, remote state encryption, and VPN/bastion access before using it for customers.

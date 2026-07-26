# DigitalOcean GPUStack Terraform

This Terraform stack creates:

- one CPU Droplet running the GPUStack server;
- optionally, one NVIDIA GPU Droplet running a GPUStack worker;
- one private VPC for the server and optional DigitalOcean worker;
- DigitalOcean Cloud Firewalls that expose SSH and the GPUStack UI only to `admin_cidrs`.

The server runs `gpustack/gpustack` with Docker through cloud-init. Terraform generates the GPUStack admin password and worker registration token unless you provide fixed values. If `enable_digitalocean_worker` is `false`, Terraform outputs RunPod custom-container settings instead of creating a DigitalOcean GPU Droplet.

## Prerequisites

- Terraform 1.6 or newer.
- A DigitalOcean API token with permission to create VPCs, Droplets, GPU Droplets, and Firewalls.
- At least one SSH key already registered in DigitalOcean.
- GPU Droplet quota and availability for your selected `region` and `gpu_worker_size`, unless `enable_digitalocean_worker` is `false`.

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
external_worker_cidrs = ["198.51.100.25/32"]
region = "tor1"
enable_digitalocean_worker = false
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

## RunPod Worker

When using RunPod instead of a DigitalOcean GPU worker, create a GPU Pod from a custom container image. Do not rely on running `docker run` inside the Pod; the Pod itself is already a RunPod-managed container.

```bash
terraform output -raw runpod_worker_image
terraform output -raw runpod_worker_start_cmd
```

Use `runpod_worker_image` as the RunPod container image and paste `runpod_worker_start_cmd` into RunPod's start command field. The command installs GPUStack into the RunPod base image, patches GPUStack's fastfetch system-info config to skip `title` and `localip` probes that can read blocked DMI paths in RunPod, and starts the worker in the foreground. It intentionally does not use the `gpustack/gpustack` image because that image's s6 init expects to run as PID 1 and can fail in RunPod Pods. The command uses `--proxy-mode tunnel`, so the RunPod worker only needs outbound access to the GPUStack server.

The server firewall must still allow the worker to reach port 80 or 443 through `external_worker_cidrs`. After creating the RunPod Pod, run `curl -fsS https://icanhazip.com` inside it, add that IP as `x.x.x.x/32` to `external_worker_cidrs`, and apply the Terraform firewall update. If the RunPod egress IP is not stable, use `external_worker_cidrs = ["0.0.0.0/0"]` only for a short lab and rely on the generated worker token.

The worker should appear on GPUStack's Workers page after the container starts. This RunPod path is still a lab workaround: GPUStack model deployment may require host-level Docker/NVIDIA Container Toolkit features that RunPod Pods do not expose like a full VM. If registration works but model instances fail to start, use a true GPU VM provider or wait for the DigitalOcean GPU quota.

To inspect server startup logs:

```bash
ssh root@$(terraform output -raw server_public_ip) docker logs gpustack-server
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

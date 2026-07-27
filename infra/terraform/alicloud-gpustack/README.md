# Alibaba Cloud GPUStack Terraform

This module deploys one GPUStack server and one GPUStack worker on Alibaba Cloud ECS.

## Feasibility

Alibaba Cloud ECS supports GPU-accelerated compute instances, including `gn` GPU families and `vgn` vGPU families. This Terraform module defaults the worker to a vGPU-style instance type because that is generally the cheaper path than full-card `gn` instances. Exact availability and hourly price are region- and zone-specific, so confirm inventory before applying.

Cost controls:

- Use `PostPaid` plus `spot_strategy = "SpotAsPriceGo"` for the GPU worker when interruption is acceptable.
- Keep `server_spot_strategy = "NoSpot"` unless you are comfortable interrupting the GPUStack control plane.
- Use a smaller vGPU worker type first, then move to a larger `gn` instance only if model size or throughput requires it.
- Set `internet_max_bandwidth_out = 0` if you only need VPN/bastion/private access.

## Prerequisites

- Terraform `>= 1.6`
- Alibaba Cloud credentials in `ALICLOUD_ACCESS_KEY` and `ALICLOUD_SECRET_KEY`, or the matching `TF_VAR_` variables
- An existing ECS SSH key pair name

By default the worker uses the same Ubuntu system image as the server. The worker bootstrap installs NVIDIA drivers with `ubuntu-drivers autoinstall`, reboots once, then continues through systemd to start GPUStack. If a GPU family needs a specific driver package, set `nvidia_driver_package`.

## Usage

```bash
cd infra/terraform/alicloud-gpustack
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan
terraform apply
```

After apply:

```bash
terraform output gpustack_ui_url
terraform output -raw gpustack_admin_password
```

## Key Variables

- `region`: Alibaba Cloud region, default `cn-hangzhou`
- `zone_id`: optional fixed server zone
- `worker_zone_id`: optional fixed worker zone
- `worker_zone_index`: selects another worker zone when `worker_zone_id` is null; increment after GPU `OperationDenied.NoStock`
- `server_instance_type`: CPU ECS type for the GPUStack server
- `gpu_worker_instance_type`: GPU ECS type for the worker
- `gpu_worker_image_id`: optional GPU worker image override
- `nvidia_driver_package`: `auto` by default; set a package such as `nvidia-driver-535-server` if needed
- `admin_cidrs`: trusted CIDRs allowed to access SSH and the GPUStack UI/API
- `server_spot_strategy`: defaults to `NoSpot`
- `spot_strategy`: worker spot strategy, `NoSpot`, `SpotAsPriceGo`, or `SpotWithPriceLimit`
- `server_system_disk_category`: defaults to `cloud_essd`
- `worker_system_disk_category`: defaults to `cloud_essd`

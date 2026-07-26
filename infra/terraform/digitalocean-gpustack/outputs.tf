output "gpustack_ui_url" {
  description = "Public URL for the GPUStack UI. Access is restricted by admin_cidrs."
  value       = "http://${digitalocean_droplet.server.ipv4_address}"
}

output "server_public_ip" {
  description = "Public IPv4 address of the GPUStack server."
  value       = digitalocean_droplet.server.ipv4_address
}

output "server_private_ip" {
  description = "Private IPv4 address of the GPUStack server."
  value       = digitalocean_droplet.server.ipv4_address_private
}

output "worker_public_ip" {
  description = "Public IPv4 address of the GPUStack worker."
  value       = try(digitalocean_droplet.worker[0].ipv4_address, null)
}

output "worker_private_ip" {
  description = "Private IPv4 address of the GPUStack worker."
  value       = try(digitalocean_droplet.worker[0].ipv4_address_private, null)
}

output "gpustack_admin_username" {
  description = "GPUStack initial admin username."
  value       = "admin"
}

output "gpustack_admin_password" {
  description = "GPUStack initial admin password."
  value       = local.admin_password
  sensitive   = true
}

output "gpustack_worker_token" {
  description = "Worker registration token shared by the server and worker."
  value       = local.worker_token
  sensitive   = true
}

output "ssh_server_command" {
  description = "SSH command for the GPUStack server."
  value       = "ssh root@${digitalocean_droplet.server.ipv4_address}"
}

output "ssh_worker_command" {
  description = "SSH command for the GPU worker."
  value       = try("ssh root@${digitalocean_droplet.worker[0].ipv4_address}", null)
}

output "runpod_worker_image" {
  description = "Container image to use for a RunPod custom GPU worker Pod."
  value       = var.runpod_worker_image
}

output "runpod_worker_start_cmd" {
  description = "Full start command for a RunPod custom GPU worker Pod."
  value       = <<-EOT
bash -lc 'set -euo pipefail
mkdir -p /workspace/.cache/gpustack /workspace/gpustack /workspace/gpustack_patch
python -m pip install --upgrade pip
python -m pip install --upgrade "${var.runpod_gpustack_package_spec}"
cat >/workspace/gpustack_patch/sitecustomize.py <<'"'"'PY'"'"'
import os
import platform
import time

import psutil

from gpustack.detectors.detector_factory import DetectorFactory
from gpustack.schemas.workers import (
    CPUInfo,
    KernelInfo,
    MemoryInfo,
    MountPoint,
    OperatingSystemInfo,
    SwapInfo,
    SystemInfo,
    UptimeInfo,
)


def _runpod_system_info(self):
    memory = psutil.virtual_memory()
    swap = psutil.swap_memory()
    mount = "/workspace" if os.path.exists("/workspace") else "/"
    disk = psutil.disk_usage(mount)

    return SystemInfo(
        cpu=CPUInfo(total=psutil.cpu_count() or 0),
        memory=MemoryInfo(
            total=memory.total,
            used=memory.used,
            utilization_rate=memory.percent,
        ),
        swap=SwapInfo(
            total=swap.total,
            used=swap.used,
            utilization_rate=swap.percent,
        ),
        filesystem=[
            MountPoint(
                name="workspace",
                mount_point=mount,
                total=disk.total,
                used=disk.used,
                free=disk.free,
                available=disk.free,
            )
        ],
        os=OperatingSystemInfo(
            name=platform.system(),
            version=platform.platform(),
        ),
        kernel=KernelInfo(
            name=platform.system(),
            release=platform.release(),
            version=platform.version(),
            architecture=platform.machine(),
        ),
        uptime=UptimeInfo(
            uptime=time.time() - psutil.boot_time(),
            boot_time=str(psutil.boot_time()),
        ),
    )


DetectorFactory.detect_system_info = _runpod_system_info
PY
export PYTHONPATH="/workspace/gpustack_patch:$${PYTHONPATH:-}"
exec gpustack start --server-url ${local.public_server_url} --token ${local.worker_token} --worker-name ${local.external_worker_name} --proxy-mode tunnel --cache-dir /workspace/.cache/gpustack --data-dir /workspace/gpustack --system-reserved '"'"'{"ram": 2, "vram": 1}'"'"''
EOT
  sensitive   = true
}

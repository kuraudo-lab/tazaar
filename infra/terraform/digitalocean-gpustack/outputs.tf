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

output "runpod_worker_command" {
  description = "Command to run inside a RunPod GPU Pod to register it as a GPUStack worker using tunnel mode."
  value       = <<-EOT
    docker run -d \
      --name gpustack-worker \
      --restart unless-stopped \
      --privileged \
      --network host \
      --volume /var/run/docker.sock:/var/run/docker.sock \
      --volume gpustack-worker-data:/var/lib/gpustack \
      --volume /workspace/.cache/gpustack:/var/cache/gpustack \
      --gpus all \
      ${var.gpustack_image} \
      --server-url ${local.public_server_url} \
      --token ${local.worker_token} \
      --worker-name ${local.external_worker_name} \
      --proxy-mode tunnel \
      --cache-dir /var/cache/gpustack \
      --system-reserved '{"ram": 2, "vram": 1}'
  EOT
  sensitive   = true
}

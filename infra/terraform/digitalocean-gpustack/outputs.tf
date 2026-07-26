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
  value       = digitalocean_droplet.worker.ipv4_address
}

output "worker_private_ip" {
  description = "Private IPv4 address of the GPUStack worker."
  value       = digitalocean_droplet.worker.ipv4_address_private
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
  value       = "ssh root@${digitalocean_droplet.worker.ipv4_address}"
}

output "gpustack_ui_url" {
  description = "Public URL for the GPUStack UI. Access is restricted by admin_cidrs."
  value       = "http://${alicloud_instance.server.public_ip}"
}

output "server_public_ip" {
  description = "Public IPv4 address of the GPUStack server."
  value       = alicloud_instance.server.public_ip
}

output "server_private_ip" {
  description = "Private IPv4 address of the GPUStack server."
  value       = alicloud_instance.server.private_ip
}

output "worker_public_ip" {
  description = "Public IPv4 address of the GPUStack worker."
  value       = alicloud_instance.worker.public_ip
}

output "worker_private_ip" {
  description = "Private IPv4 address of the GPUStack worker."
  value       = alicloud_instance.worker.private_ip
}

output "zone_id" {
  description = "Alibaba Cloud zone used by the GPUStack server."
  value       = local.server_zone_id
}

output "worker_zone_id" {
  description = "Alibaba Cloud zone used by the GPU worker."
  value       = local.worker_zone_id
}

output "server_image_id" {
  description = "ECS image ID used by the server."
  value       = local.server_image_id
}

output "worker_image_id" {
  description = "ECS image ID used by the worker."
  value       = local.worker_image_id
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
  value       = "ssh root@${alicloud_instance.server.public_ip}"
}

output "ssh_worker_command" {
  description = "SSH command for the GPU worker."
  value       = "ssh root@${alicloud_instance.worker.public_ip}"
}

variable "digitalocean_token" {
  description = "DigitalOcean API token. Prefer setting TF_VAR_digitalocean_token or DIGITALOCEAN_TOKEN in your shell."
  type        = string
  default     = null
  sensitive   = true
}

variable "project_name" {
  description = "Name prefix used for DigitalOcean resources."
  type        = string
  default     = "tazaar-gpustack"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,40}$", var.project_name))
    error_message = "project_name must be 3-41 lowercase letters, numbers, or hyphens, starting with a letter."
  }
}

variable "region" {
  description = "DigitalOcean region for all resources. Use a region where your selected GPU Droplet size is available."
  type        = string
  default     = "tor1"
}

variable "vpc_ip_range" {
  description = "CIDR block for the private VPC. Used by the server and optional DigitalOcean worker."
  type        = string
  default     = "10.24.0.0/20"
}

variable "ssh_keys" {
  description = "DigitalOcean SSH key IDs or fingerprints to inject into the droplets."
  type        = list(string)

  validation {
    condition     = length(var.ssh_keys) > 0
    error_message = "ssh_keys must include at least one DigitalOcean SSH key ID or fingerprint."
  }
}

variable "admin_cidrs" {
  description = "CIDR ranges allowed to reach SSH and the GPUStack UI/API on the server public IP."
  type        = list(string)

  validation {
    condition     = length(var.admin_cidrs) > 0
    error_message = "admin_cidrs must include at least one trusted CIDR, for example your current public IP as x.x.x.x/32."
  }
}

variable "external_worker_cidrs" {
  description = "CIDR ranges allowed to reach the GPUStack server UI/API for externally hosted workers such as RunPod. Use a specific worker egress IP when possible."
  type        = list(string)
  default     = []
}

variable "server_size" {
  description = "CPU Droplet size for the GPUStack server."
  type        = string
  default     = "s-2vcpu-4gb"
}

variable "server_image" {
  description = "Droplet image slug for the GPUStack server."
  type        = string
  default     = "ubuntu-24-04-x64"
}

variable "gpu_worker_size" {
  description = "GPU Droplet size slug for the worker. Confirm current availability with `doctl compute size list` before apply."
  type        = string
  default     = "gpu-4000adax1-20gb"
}

variable "enable_digitalocean_worker" {
  description = "Create the DigitalOcean GPU worker Droplet. Disable this when using an external worker such as RunPod."
  type        = bool
  default     = false
}

variable "gpu_worker_image" {
  description = "DigitalOcean NVIDIA AI/ML-ready GPU image slug. For single NVIDIA GPU Droplets, DigitalOcean documents gpu-h100x1-base even for non-H100 single GPU plans."
  type        = string
  default     = "gpu-h100x1-base"
}

variable "gpustack_image" {
  description = "GPUStack Docker image to run on server and worker."
  type        = string
  default     = "gpustack/gpustack:latest"
}

variable "runpod_worker_image" {
  description = "RunPod-compatible base image for an external worker. Do not use gpustack/gpustack here because its s6 init expects to run as PID 1."
  type        = string
  default     = "runpod/pytorch:2.4.0-py3.11-cuda12.4.1-devel-ubuntu22.04"
}

variable "runpod_gpustack_package_spec" {
  description = "Python package spec installed at RunPod worker startup."
  type        = string
  default     = "gpustack[all]"
}

variable "enable_backups" {
  description = "Enable DigitalOcean backups for both droplets."
  type        = bool
  default     = false
}

variable "enable_ipv6" {
  description = "Enable IPv6 on both droplets."
  type        = bool
  default     = false
}

variable "server_bootstrap_password" {
  description = "Optional fixed GPUStack admin bootstrap password. If null, Terraform generates one."
  type        = string
  default     = null
  sensitive   = true
}

variable "worker_token" {
  description = "Optional fixed GPUStack worker registration token. If null, Terraform generates one."
  type        = string
  default     = null
  sensitive   = true
}

variable "alicloud_access_key" {
  description = "Alibaba Cloud access key. Prefer ALICLOUD_ACCESS_KEY or TF_VAR_alicloud_access_key."
  type        = string
  default     = null
  sensitive   = true
}

variable "alicloud_secret_key" {
  description = "Alibaba Cloud secret key. Prefer ALICLOUD_SECRET_KEY or TF_VAR_alicloud_secret_key."
  type        = string
  default     = null
  sensitive   = true
}

variable "project_name" {
  description = "Name prefix used for Alibaba Cloud resources."
  type        = string
  default     = "tazaar-gpustack"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{2,40}$", var.project_name))
    error_message = "project_name must be 3-41 lowercase letters, numbers, or hyphens, starting with a letter."
  }
}

variable "region" {
  description = "Alibaba Cloud region for all resources. Pick a region where the selected GPU ECS instance type has inventory."
  type        = string
  default     = "cn-hangzhou"
}

variable "zone_id" {
  description = "Optional server zone ID. If null, Terraform selects the first zone where server_instance_type is available."
  type        = string
  default     = null
}

variable "worker_zone_id" {
  description = "Optional worker zone ID. Use this to move the GPU worker when the selected zone has no real-time stock."
  type        = string
  default     = null
}

variable "worker_zone_index" {
  description = "Index into the available GPU worker zones when worker_zone_id is null. Increment this to try the next zone after an OperationDenied.NoStock error."
  type        = number
  default     = 0

  validation {
    condition     = var.worker_zone_index >= 0
    error_message = "worker_zone_index must be zero or greater."
  }
}

variable "vpc_cidr_block" {
  description = "CIDR block for the VPC."
  type        = string
  default     = "10.25.0.0/16"
}

variable "vswitch_cidr_block" {
  description = "CIDR block for the server vSwitch."
  type        = string
  default     = "10.25.1.0/24"
}

variable "worker_vswitch_cidr_block" {
  description = "CIDR block for the worker vSwitch."
  type        = string
  default     = "10.25.2.0/24"
}

variable "key_name" {
  description = "Alibaba Cloud SSH key pair name to inject into the ECS instances."
  type        = string

  validation {
    condition     = length(var.key_name) > 0
    error_message = "key_name must be an existing Alibaba Cloud ECS SSH key pair name."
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
  description = "CIDR ranges allowed to reach the GPUStack server UI/API for externally hosted workers."
  type        = list(string)
  default     = []
}

variable "server_instance_type" {
  description = "CPU ECS instance type for the GPUStack server."
  type        = string
  default     = "ecs.u1-c1m2.large"
}

variable "gpu_worker_instance_type" {
  description = "GPU ECS instance type for the worker. Cheap options vary by region; vGPU or spot instances are usually the lowest cost."
  type        = string
  default     = "ecs.vgn6i-m4-vws.xlarge"
}

variable "server_image_id" {
  description = "Optional ECS image ID for the server. If null, the latest matching Ubuntu system image is used."
  type        = string
  default     = null
}

variable "gpu_worker_image_id" {
  description = "Optional ECS image ID for the GPU worker. If null, the worker uses the same Ubuntu image as the server and installs NVIDIA drivers at boot."
  type        = string
  default     = null
}

variable "nvidia_driver_package" {
  description = "NVIDIA driver package to install on the GPU worker. Use auto to let ubuntu-drivers select the recommended package."
  type        = string
  default     = "auto"
}

variable "image_name_regex" {
  description = "System image name regex used when image IDs are omitted."
  type        = string
  default     = "^ubuntu_24_04_x64.*"
}

variable "server_system_disk_category" {
  description = "System disk category for the GPUStack server."
  type        = string
  default     = "cloud_essd"
}

variable "worker_system_disk_category" {
  description = "System disk category for the GPU worker."
  type        = string
  default     = "cloud_essd"
}

variable "server_system_disk_size" {
  description = "Server system disk size in GiB."
  type        = number
  default     = 80
}

variable "worker_system_disk_size" {
  description = "Worker system disk size in GiB."
  type        = number
  default     = 120
}

variable "instance_charge_type" {
  description = "ECS billing mode. Use PostPaid for pay-as-you-go or PrePaid for subscription."
  type        = string
  default     = "PostPaid"

  validation {
    condition     = contains(["PostPaid", "PrePaid"], var.instance_charge_type)
    error_message = "instance_charge_type must be PostPaid or PrePaid."
  }
}

variable "spot_strategy" {
  description = "Spot strategy for the GPU worker when instance_charge_type is PostPaid. NoSpot, SpotAsPriceGo, or SpotWithPriceLimit."
  type        = string
  default     = "NoSpot"

  validation {
    condition     = contains(["NoSpot", "SpotAsPriceGo", "SpotWithPriceLimit"], var.spot_strategy)
    error_message = "spot_strategy must be NoSpot, SpotAsPriceGo, or SpotWithPriceLimit."
  }
}

variable "spot_price_limit" {
  description = "Optional maximum hourly worker spot price when spot_strategy is SpotWithPriceLimit."
  type        = number
  default     = null
}

variable "server_spot_strategy" {
  description = "Spot strategy for the CPU GPUStack server. Keep NoSpot unless server interruptions are acceptable."
  type        = string
  default     = "NoSpot"

  validation {
    condition     = contains(["NoSpot", "SpotAsPriceGo", "SpotWithPriceLimit"], var.server_spot_strategy)
    error_message = "server_spot_strategy must be NoSpot, SpotAsPriceGo, or SpotWithPriceLimit."
  }
}

variable "server_spot_price_limit" {
  description = "Optional maximum hourly server spot price when server_spot_strategy is SpotWithPriceLimit."
  type        = number
  default     = null
}

variable "internet_max_bandwidth_out" {
  description = "Public outbound bandwidth in Mbps. Set to 0 to avoid assigning public IPs."
  type        = number
  default     = 10
}

variable "internet_charge_type" {
  description = "Public bandwidth billing mode."
  type        = string
  default     = "PayByTraffic"
}

variable "gpustack_image" {
  description = "GPUStack Docker image to run on server and worker."
  type        = string
  default     = "quay.io/gpustack/gpustack:latest"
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

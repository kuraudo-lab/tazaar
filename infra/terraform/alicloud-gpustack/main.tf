data "alicloud_zones" "worker" {
  available_instance_type     = var.gpu_worker_instance_type
  available_resource_creation = "Instance"
}

data "alicloud_zones" "server" {
  available_instance_type     = var.server_instance_type
  available_resource_creation = "Instance"
}

data "alicloud_images" "ubuntu" {
  owners      = "system"
  name_regex  = var.image_name_regex
  most_recent = true
}

locals {
  server_zone_ids     = [for zone in data.alicloud_zones.server.zones : zone.id]
  worker_zone_ids     = [for zone in data.alicloud_zones.worker.zones : zone.id]
  server_zone_id      = coalesce(var.zone_id, try(local.server_zone_ids[0], "__NO_MATCHING_SERVER_ZONE__"))
  worker_zone_id      = coalesce(var.worker_zone_id, try(local.worker_zone_ids[var.worker_zone_index], "__NO_MATCHING_WORKER_ZONE__"))
  admin_password      = coalesce(var.server_bootstrap_password, random_password.admin_password.result)
  worker_token        = coalesce(var.worker_token, random_password.worker_token.result)
  server_access_cidrs = distinct(concat(var.admin_cidrs, var.external_worker_cidrs))
  common_tags = {
    Project = var.project_name
    App     = "gpustack"
  }
  server_image_id = coalesce(var.server_image_id, data.alicloud_images.ubuntu.images[0].id)
  worker_image_id = coalesce(var.gpu_worker_image_id, local.server_image_id)
}

resource "terraform_data" "zone_selection" {
  input = {
    server = local.server_zone_id
    worker = local.worker_zone_id
  }

  lifecycle {
    precondition {
      condition     = local.server_zone_id != "__NO_MATCHING_SERVER_ZONE__"
      error_message = "No Alibaba Cloud zone in region ${var.region} matched server_instance_type=${var.server_instance_type}. Set zone_id explicitly, choose another region, or choose another server instance type."
    }

    precondition {
      condition     = local.worker_zone_id != "__NO_MATCHING_WORKER_ZONE__"
      error_message = "No Alibaba Cloud zone in region ${var.region} matched gpu_worker_instance_type=${var.gpu_worker_instance_type} at worker_zone_index=${var.worker_zone_index}. Set worker_zone_id explicitly, choose another region, choose another GPU instance type, or lower worker_zone_index."
    }
  }
}

resource "random_password" "admin_password" {
  length  = 24
  special = false
}

resource "random_password" "worker_token" {
  length  = 32
  special = false
}

resource "alicloud_vpc" "gpustack" {
  vpc_name   = "${var.project_name}-vpc"
  cidr_block = var.vpc_cidr_block
  tags       = local.common_tags
}

resource "alicloud_vswitch" "gpustack" {
  vpc_id       = alicloud_vpc.gpustack.id
  zone_id      = local.server_zone_id
  cidr_block   = var.vswitch_cidr_block
  vswitch_name = "${var.project_name}-vsw"
  tags         = local.common_tags

  depends_on = [terraform_data.zone_selection]
}

resource "alicloud_vswitch" "worker" {
  vpc_id       = alicloud_vpc.gpustack.id
  zone_id      = local.worker_zone_id
  cidr_block   = var.worker_vswitch_cidr_block
  vswitch_name = "${var.project_name}-worker-vsw"
  tags         = merge(local.common_tags, { Role = "worker" })

  depends_on = [terraform_data.zone_selection]
}

resource "alicloud_security_group" "server" {
  security_group_name = "${var.project_name}-server-sg"
  description         = "GPUStack server access"
  vpc_id              = alicloud_vpc.gpustack.id
  tags                = merge(local.common_tags, { Role = "server" })
}

resource "alicloud_security_group" "worker" {
  security_group_name = "${var.project_name}-worker-sg"
  description         = "GPUStack worker access"
  vpc_id              = alicloud_vpc.gpustack.id
  tags                = merge(local.common_tags, { Role = "worker" })
}

resource "alicloud_security_group_rule" "server_ssh" {
  for_each = toset(var.admin_cidrs)

  type              = "ingress"
  ip_protocol       = "tcp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "22/22"
  priority          = 1
  security_group_id = alicloud_security_group.server.id
  cidr_ip           = each.value
}

resource "alicloud_security_group_rule" "worker_ssh" {
  for_each = toset(var.admin_cidrs)

  type              = "ingress"
  ip_protocol       = "tcp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "22/22"
  priority          = 1
  security_group_id = alicloud_security_group.worker.id
  cidr_ip           = each.value
}

resource "alicloud_security_group_rule" "server_http" {
  for_each = toset(local.server_access_cidrs)

  type              = "ingress"
  ip_protocol       = "tcp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "80/80"
  priority          = 1
  security_group_id = alicloud_security_group.server.id
  cidr_ip           = each.value
}

resource "alicloud_security_group_rule" "server_https" {
  for_each = toset(local.server_access_cidrs)

  type              = "ingress"
  ip_protocol       = "tcp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "443/443"
  priority          = 1
  security_group_id = alicloud_security_group.server.id
  cidr_ip           = each.value
}

resource "alicloud_security_group_rule" "server_from_worker_tcp" {
  type                     = "ingress"
  ip_protocol              = "tcp"
  nic_type                 = "intranet"
  policy                   = "accept"
  port_range               = "1/65535"
  priority                 = 1
  security_group_id        = alicloud_security_group.server.id
  source_security_group_id = alicloud_security_group.worker.id
}

resource "alicloud_security_group_rule" "server_from_worker_udp" {
  type                     = "ingress"
  ip_protocol              = "udp"
  nic_type                 = "intranet"
  policy                   = "accept"
  port_range               = "1/65535"
  priority                 = 1
  security_group_id        = alicloud_security_group.server.id
  source_security_group_id = alicloud_security_group.worker.id
}

resource "alicloud_security_group_rule" "worker_from_server_tcp" {
  type                     = "ingress"
  ip_protocol              = "tcp"
  nic_type                 = "intranet"
  policy                   = "accept"
  port_range               = "10150/10151"
  priority                 = 1
  security_group_id        = alicloud_security_group.worker.id
  source_security_group_id = alicloud_security_group.server.id
}

resource "alicloud_security_group_rule" "worker_service_from_server_tcp" {
  type                     = "ingress"
  ip_protocol              = "tcp"
  nic_type                 = "intranet"
  policy                   = "accept"
  port_range               = "40000/41999"
  priority                 = 1
  security_group_id        = alicloud_security_group.worker.id
  source_security_group_id = alicloud_security_group.server.id
}

resource "alicloud_instance" "server" {
  instance_name              = "${var.project_name}-server"
  host_name                  = "gpustack-server"
  image_id                   = local.server_image_id
  instance_type              = var.server_instance_type
  availability_zone          = local.server_zone_id
  vswitch_id                 = alicloud_vswitch.gpustack.id
  security_groups            = [alicloud_security_group.server.id]
  key_name                   = var.key_name
  instance_charge_type       = var.instance_charge_type
  spot_strategy              = var.server_spot_strategy
  spot_price_limit           = var.server_spot_price_limit
  internet_charge_type       = var.internet_charge_type
  internet_max_bandwidth_out = var.internet_max_bandwidth_out
  system_disk_category       = var.server_system_disk_category
  system_disk_size           = var.server_system_disk_size
  tags                       = merge(local.common_tags, { Role = "server" })

  user_data = templatefile("${path.module}/cloud-init/server.yaml.tftpl", {
    gpustack_image     = var.gpustack_image
    admin_password     = local.admin_password
    worker_token       = local.worker_token
    gpustack_data_dir  = "/var/lib/gpustack"
    gpustack_cache_dir = "/var/cache/gpustack"
  })

  lifecycle {
    ignore_changes = [user_data]
  }

  depends_on = [terraform_data.zone_selection]
}

resource "alicloud_instance" "worker" {
  instance_name              = "${var.project_name}-worker-1"
  host_name                  = "gpustack-worker-1"
  image_id                   = local.worker_image_id
  instance_type              = var.gpu_worker_instance_type
  availability_zone          = local.worker_zone_id
  vswitch_id                 = alicloud_vswitch.worker.id
  security_groups            = [alicloud_security_group.worker.id]
  key_name                   = var.key_name
  instance_charge_type       = var.instance_charge_type
  spot_strategy              = var.spot_strategy
  spot_price_limit           = var.spot_price_limit
  internet_charge_type       = var.internet_charge_type
  internet_max_bandwidth_out = var.internet_max_bandwidth_out
  system_disk_category       = var.worker_system_disk_category
  system_disk_size           = var.worker_system_disk_size
  tags                       = merge(local.common_tags, { Role = "worker" })

  user_data = templatefile("${path.module}/cloud-init/worker.yaml.tftpl", {
    gpustack_image        = var.gpustack_image
    worker_token          = local.worker_token
    server_private_url    = "http://${alicloud_instance.server.private_ip}"
    worker_name           = "${var.project_name}-worker-1"
    gpustack_data_dir     = "/var/lib/gpustack"
    gpustack_cache_dir    = "/var/cache/gpustack"
    worker_port           = "10150"
    worker_metrics_port   = "10151"
    service_port_range    = "40000-40063"
    ray_port_range        = "41000-41999"
    system_reserved_ram   = "2"
    system_reserved_vram  = "1"
    nvidia_driver_package = var.nvidia_driver_package
  })

  depends_on = [
    alicloud_instance.server,
    terraform_data.zone_selection,
  ]

  lifecycle {
    ignore_changes = [user_data]
  }
}

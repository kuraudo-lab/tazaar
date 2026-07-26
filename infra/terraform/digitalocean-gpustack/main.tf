locals {
  base_tags = [
    "tazaar",
    "gpustack",
    var.project_name,
  ]

  server_role_tag = "${var.project_name}-server"
  worker_role_tag = "${var.project_name}-worker"
  server_tags     = concat(local.base_tags, [local.server_role_tag])
  worker_tags     = concat(local.base_tags, [local.worker_role_tag])

  admin_password       = coalesce(var.server_bootstrap_password, random_password.admin_password.result)
  worker_token         = coalesce(var.worker_token, random_password.worker_token.result)
  server_access_cidrs  = distinct(concat(var.admin_cidrs, var.external_worker_cidrs))
  public_server_url    = "http://${digitalocean_droplet.server.ipv4_address}"
  external_worker_name = "${var.project_name}-runpod-worker"
}

resource "random_password" "admin_password" {
  length  = 24
  special = false
}

resource "random_password" "worker_token" {
  length  = 32
  special = false
}

resource "digitalocean_vpc" "gpustack" {
  name     = "${var.project_name}-vpc"
  region   = var.region
  ip_range = var.vpc_ip_range
}

resource "digitalocean_droplet" "server" {
  name       = "${var.project_name}-server"
  image      = var.server_image
  region     = var.region
  size       = var.server_size
  vpc_uuid   = digitalocean_vpc.gpustack.id
  ssh_keys   = var.ssh_keys
  backups    = var.enable_backups
  ipv6       = var.enable_ipv6
  monitoring = true
  tags       = local.server_tags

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
}

resource "digitalocean_droplet" "worker" {
  count = var.enable_digitalocean_worker ? 1 : 0

  name       = "${var.project_name}-worker-1"
  image      = var.gpu_worker_image
  region     = var.region
  size       = var.gpu_worker_size
  vpc_uuid   = digitalocean_vpc.gpustack.id
  ssh_keys   = var.ssh_keys
  backups    = var.enable_backups
  ipv6       = var.enable_ipv6
  monitoring = true
  tags       = local.worker_tags

  user_data = templatefile("${path.module}/cloud-init/worker.yaml.tftpl", {
    gpustack_image       = var.gpustack_image
    worker_token         = local.worker_token
    server_private_url   = "http://${digitalocean_droplet.server.ipv4_address_private}"
    worker_name          = "${var.project_name}-worker-1"
    gpustack_data_dir    = "/var/lib/gpustack"
    gpustack_cache_dir   = "/var/cache/gpustack"
    worker_port          = "10150"
    worker_metrics_port  = "10151"
    service_port_range   = "40000-40063"
    ray_port_range       = "41000-41999"
    system_reserved_ram  = "2"
    system_reserved_vram = "1"
  })

  depends_on = [digitalocean_droplet.server]
}

resource "digitalocean_firewall" "server" {
  name        = "${var.project_name}-server-fw"
  droplet_ids = [digitalocean_droplet.server.id]

  inbound_rule {
    protocol         = "tcp"
    port_range       = "22"
    source_addresses = var.admin_cidrs
  }

  inbound_rule {
    protocol         = "tcp"
    port_range       = "80"
    source_addresses = local.server_access_cidrs
  }

  inbound_rule {
    protocol         = "tcp"
    port_range       = "443"
    source_addresses = local.server_access_cidrs
  }

  dynamic "inbound_rule" {
    for_each = var.enable_digitalocean_worker ? [1] : []

    content {
      protocol    = "tcp"
      port_range  = "1-65535"
      source_tags = [local.worker_role_tag]
    }
  }

  dynamic "inbound_rule" {
    for_each = var.enable_digitalocean_worker ? [1] : []

    content {
      protocol    = "udp"
      port_range  = "1-65535"
      source_tags = [local.worker_role_tag]
    }
  }

  inbound_rule {
    protocol         = "icmp"
    source_addresses = var.admin_cidrs
  }

  dynamic "inbound_rule" {
    for_each = var.enable_digitalocean_worker ? [1] : []

    content {
      protocol    = "icmp"
      source_tags = [local.worker_role_tag]
    }
  }

  outbound_rule {
    protocol              = "tcp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "udp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "icmp"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }
}

resource "digitalocean_firewall" "worker" {
  count = var.enable_digitalocean_worker ? 1 : 0

  name        = "${var.project_name}-worker-fw"
  droplet_ids = [digitalocean_droplet.worker[0].id]

  inbound_rule {
    protocol         = "tcp"
    port_range       = "22"
    source_addresses = var.admin_cidrs
  }

  inbound_rule {
    protocol    = "tcp"
    port_range  = "10150-10151"
    source_tags = [local.server_role_tag]
  }

  inbound_rule {
    protocol    = "tcp"
    port_range  = "40000-40063"
    source_tags = [local.server_role_tag]
  }

  inbound_rule {
    protocol    = "tcp"
    port_range  = "41000-41999"
    source_tags = [local.server_role_tag]
  }

  inbound_rule {
    protocol    = "icmp"
    source_tags = [local.server_role_tag]
  }

  outbound_rule {
    protocol              = "tcp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "udp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }

  outbound_rule {
    protocol              = "icmp"
    destination_addresses = ["0.0.0.0/0", "::/0"]
  }
}

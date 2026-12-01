locals {
  gateway = cidrhost(var.network_cidr, 1)
  prefix  = split("/", var.network_cidr)[1]
  ssh_key = trimspace(file(pathexpand(var.ssh_public_key_path)))
}

# Storage pool where all lab disks live
resource "libvirt_pool" "lab" {
  name = "justalab"
  type = "dir"

  target {
    path = var.pool_path
  }
}

# Isolated NAT network with internal DNS (*.justalab.lan)
resource "libvirt_network" "lab" {
  name      = "justalab"
  mode      = "nat"
  domain    = var.domain
  addresses = [var.network_cidr]
  autostart = true

  # Nodes use static IPs set by cloud-init
  dhcp {
    enabled = false
  }

  dns {
    enabled    = true
    local_only = true

    dynamic "hosts" {
      for_each = var.nodes
      content {
        hostname = hosts.key
        ip       = hosts.value.ip
      }
    }
  }
}

# Ubuntu cloud image, downloaded once and shared as a backing file
resource "libvirt_volume" "base" {
  name   = "ubuntu-noble-base.qcow2"
  pool   = libvirt_pool.lab.name
  source = var.base_image_url
  format = "qcow2"
}

# One thin-provisioned disk per node, on top of the base image
resource "libvirt_volume" "disk" {
  for_each = var.nodes

  name           = "${each.key}.qcow2"
  pool           = libvirt_pool.lab.name
  base_volume_id = libvirt_volume.base.id
  size           = each.value.disk_gb * 1024 * 1024 * 1024
  format         = "qcow2"
}

# cloud-init: hostname, admin user, SSH key and static IP
resource "libvirt_cloudinit_disk" "init" {
  for_each = var.nodes

  name = "${each.key}-cloudinit.iso"
  pool = libvirt_pool.lab.name

  user_data = templatefile("${path.module}/templates/user-data.yaml.tftpl", {
    hostname = each.key
    fqdn     = "${each.key}.${var.domain}"
    user     = var.vm_user
    ssh_key  = local.ssh_key
  })

  network_config = templatefile("${path.module}/templates/network-config.yaml.tftpl", {
    ip      = each.value.ip
    prefix  = local.prefix
    gateway = local.gateway
    domain  = var.domain
  })
}

resource "libvirt_domain" "node" {
  for_each = var.nodes

  name       = each.key
  vcpu       = each.value.vcpu
  memory     = each.value.memory_mb
  autostart  = false
  qemu_agent = true
  cloudinit  = libvirt_cloudinit_disk.init[each.key].id

  cpu {
    mode = "host-passthrough"
  }

  network_interface {
    network_id     = libvirt_network.lab.id
    hostname       = each.key
    addresses      = [each.value.ip]
    wait_for_lease = false
  }

  disk {
    volume_id = libvirt_volume.disk[each.key].id
  }

  console {
    type        = "pty"
    target_type = "serial"
    target_port = "0"
  }

  graphics {
    type        = "vnc"
    listen_type = "address"
    autoport    = true
  }
}

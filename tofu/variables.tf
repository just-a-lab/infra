variable "libvirt_uri" {
  description = "Libvirt connection URI of the KVM host."
  type        = string
  default     = "qemu:///system"
}

variable "pool_path" {
  description = "Directory on the host where the lab disks are stored."
  type        = string
  default     = "/var/lib/libvirt/images/justalab"
}

variable "base_image_url" {
  description = "Ubuntu cloud image used as the base disk for every node."
  type        = string
  default     = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
}

variable "network_cidr" {
  description = "Private NAT network for the lab."
  type        = string
  default     = "10.10.10.0/24"
}

variable "domain" {
  description = "Internal DNS domain of the company."
  type        = string
  default     = "justalab.lan"
}

variable "vm_user" {
  description = "Admin user created on every node by cloud-init."
  type        = string
  default     = "ops"
}

variable "ssh_public_key_path" {
  description = "Public SSH key allowed to log in to the nodes."
  type        = string
  default     = "~/.ssh/justalab_ed25519.pub"
}

variable "nodes" {
  description = "Cluster nodes: k3s control plane and workers."
  type = map(object({
    vcpu      = number
    memory_mb = number
    disk_gb   = number
    ip        = string
  }))
  default = {
    "k3s-cp-1" = { vcpu = 2, memory_mb = 4096, disk_gb = 40, ip = "10.10.10.10" }
    "k3s-w-1"  = { vcpu = 4, memory_mb = 8192, disk_gb = 60, ip = "10.10.10.11" }
    "k3s-w-2"  = { vcpu = 4, memory_mb = 8192, disk_gb = 60, ip = "10.10.10.12" }
  }
}

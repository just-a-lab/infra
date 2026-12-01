output "nodes" {
  description = "Node name => IP address."
  value       = { for name, node in var.nodes : name => node.ip }
}

output "ssh_commands" {
  description = "Ready-to-use SSH commands for each node."
  value = {
    for name, node in var.nodes :
    name => "ssh -i ${trimsuffix(var.ssh_public_key_path, ".pub")} ${var.vm_user}@${node.ip}"
  }
}

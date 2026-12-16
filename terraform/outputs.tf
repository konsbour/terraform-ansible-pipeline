output "servers" {
  description = "Server name => SSH port on localhost"
  value       = { for i, c in docker_container.server : c.name => var.ssh_port_base + i + 1 }
}

output "inventory_file" {
  description = "Ansible inventory generated for the servers"
  value       = abspath(local_file.inventory.filename)
}

output "ssh_example" {
  description = "How to SSH into the first server"
  value       = "ssh -i ${abspath(local_sensitive_file.private_key.filename)} -p ${var.ssh_port_base + 1} ansible@127.0.0.1"
}

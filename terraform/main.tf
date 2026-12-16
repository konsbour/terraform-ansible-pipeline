# 1. An SSH key pair that only Ansible uses
resource "tls_private_key" "ansible" {
  algorithm = "ED25519"
}

resource "local_sensitive_file" "private_key" {
  content         = tls_private_key.ansible.private_key_openssh
  filename        = "${path.module}/../.ssh/id_ed25519"
  file_permission = "0600"
}

# 2. A server image: Ubuntu 24.04 + SSH + Python (what Ansible needs on a target)
resource "docker_image" "server" {
  name = "${var.name_prefix}:latest"

  build {
    context = "${path.module}/../server-image"
  }

  triggers = {
    dockerfile = filesha1("${path.module}/../server-image/Dockerfile")
    entrypoint = filesha1("${path.module}/../server-image/entrypoint.sh")
  }
}

resource "docker_network" "lab" {
  name = "${var.name_prefix}-net"
}

# 3. The servers; the public key is handed to each one at start-up
resource "docker_container" "server" {
  count = var.server_count

  name     = "${var.name_prefix}-${count.index + 1}"
  hostname = "${var.name_prefix}-${count.index + 1}"
  image    = docker_image.server.image_id
  env      = ["AUTHORIZED_KEY=${tls_private_key.ansible.public_key_openssh}"]

  ports {
    internal = 22
    external = var.ssh_port_base + count.index + 1
  }

  networks_advanced {
    name = docker_network.lab.name
  }
}

# 4. The Ansible inventory, generated from what was just created
resource "local_file" "inventory" {
  filename        = "${path.module}/../inventory/hosts.ini"
  file_permission = "0644"
  content = templatefile("${path.module}/inventory.tftpl", {
    group    = replace(var.name_prefix, "-", "_")
    key_path = abspath(local_sensitive_file.private_key.filename)
    servers = [
      for i, c in docker_container.server : {
        name = c.name
        port = var.ssh_port_base + i + 1
      }
    ]
  })
}

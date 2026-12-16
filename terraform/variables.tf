variable "server_count" {
  description = "How many servers (containers with SSH) to create"
  type        = number
  default     = 2

  validation {
    condition     = var.server_count >= 1 && var.server_count <= 5
    error_message = "server_count must be between 1 and 5."
  }
}

variable "ssh_port_base" {
  description = "Server N listens for SSH on localhost port ssh_port_base + N"
  type        = number
  default     = 2220
}

variable "name_prefix" {
  description = "Prefix for container names and the inventory group"
  type        = string
  default     = "lab-server"
}

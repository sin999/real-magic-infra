variable "host" {
  description = "Address Terraform connects to over SSH. Must be the public address the domains resolve to."
  type        = string
}

variable "ssh_user" {
  description = "SSH user with passwordless sudo on the host."
  type        = string
  default     = "ubuntu"
}

variable "ssh_private_key_path" {
  description = "Path to the private key used for SSH authentication."
  type        = string
}

variable "ssh_port" {
  description = "SSH port of the host."
  type        = number
  default     = 22
}

variable "stack_dir" {
  description = "Directory on the host holding the compose file and the Caddyfile."
  type        = string
  default     = "/opt/real-magic"
}

variable "stack_name" {
  description = "Compose project name."
  type        = string
  default     = "real-magic"
}

variable "acme_email" {
  description = "Contact address of the Let's Encrypt account Caddy registers."
  type        = string
  default     = "sin66632@gmail.com"
}

variable "acme_staging" {
  description = "Issue untrusted staging certificates instead of real ones. Use while DNS or firewall rules are still in flux."
  type        = bool
  default     = false
}

variable "sites" {
  description = "Domains served by Caddy. A site with no upstream answers with its placeholder text, which is enough for Caddy to obtain a certificate."
  type = map(object({
    domain      = string
    upstream    = optional(string)
    placeholder = optional(string, "Not deployed yet")
  }))
  default = {
    api = { domain = "api.real-magic.net", placeholder = "real-magic api: not deployed yet" }
    www = { domain = "www.real-magic.net", placeholder = "real-magic: not deployed yet" }
  }
}

variable "caddy_image" {
  description = "Caddy image tag."
  type        = string
  default     = "caddy:2.9-alpine"
}

variable "caddy_memory_limit" {
  description = "Memory ceiling for the Caddy container."
  type        = string
  default     = "128m"
}

variable "docker_log_max_size" {
  description = "Per-container log file size before rotation. Keeps a small disk from filling up."
  type        = string
  default     = "10m"
}

variable "docker_log_max_file" {
  description = "Number of rotated log files kept per container."
  type        = number
  default     = 3
}

variable "swap_size_mb" {
  description = "Swap file created on the host. Set to 0 to skip. Meaningful headroom on a 2GB node."
  type        = number
  default     = 2048
}

variable "swappiness" {
  description = "vm.swappiness applied to the host. Low values keep swap as a safety net instead of a hot path."
  type        = number
  default     = 10
}

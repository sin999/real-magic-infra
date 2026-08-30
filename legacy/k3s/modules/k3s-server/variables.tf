variable "host" {
  description = "Address Terraform connects to over SSH to install the k3s server."
  type        = string
}

variable "ssh_user" {
  description = "SSH user with passwordless sudo on the server node."
  type        = string
}

variable "ssh_private_key_path" {
  description = "Path to the private key used for SSH authentication."
  type        = string
}

variable "ssh_port" {
  description = "SSH port of the server node."
  type        = number
  default     = 22
}

variable "k3s_version" {
  description = "k3s release to install, for example v1.31.5+k3s1. Empty string installs the current stable release."
  type        = string
  default     = ""
}

variable "k3s_token" {
  description = "Shared cluster token used by agents to join."
  type        = string
  sensitive   = true
}

variable "node_ip" {
  description = "IPv4 address k3s advertises for this node. Defaults to the address autodetected by k3s."
  type        = string
  default     = null
}

variable "node_external_ip" {
  description = "Public IPv4 address advertised for this node when it differs from node_ip."
  type        = string
  default     = null
}

variable "tls_sans" {
  description = "Extra hostnames and addresses added to the API server certificate."
  type        = list(string)
  default     = []
}

variable "disable_components" {
  description = "Bundled k3s components to disable, for example traefik or servicelb."
  type        = list(string)
  default     = []
}

variable "taint_server" {
  description = "Keep workloads off the control plane node by tainting it with CriticalAddonsOnly."
  type        = bool
  default     = false
}

variable "extra_args" {
  description = "Additional arguments appended to the k3s server command line."
  type        = list(string)
  default     = []
}

variable "node_labels" {
  description = "Labels applied to the server node at registration time."
  type        = map(string)
  default     = {}
}

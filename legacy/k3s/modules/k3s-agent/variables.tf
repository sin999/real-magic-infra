variable "host" {
  description = "Address Terraform connects to over SSH to install the k3s agent."
  type        = string
}

variable "ssh_user" {
  description = "SSH user with passwordless sudo on the agent node."
  type        = string
}

variable "ssh_private_key_path" {
  description = "Path to the private key used for SSH authentication."
  type        = string
}

variable "ssh_port" {
  description = "SSH port of the agent node."
  type        = number
  default     = 22
}

variable "k3s_version" {
  description = "k3s release to install. Must match the control plane release."
  type        = string
  default     = ""
}

variable "k3s_token" {
  description = "Shared cluster token issued by the control plane."
  type        = string
  sensitive   = true
}

variable "server_url" {
  description = "API endpoint of the control plane, for example https://10.0.0.1:6443."
  type        = string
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

variable "node_labels" {
  description = "Labels applied to the agent node at registration time."
  type        = map(string)
  default     = {}
}

variable "node_taints" {
  description = "Taints applied to the agent node at registration time, for example workload=gpu:NoSchedule."
  type        = list(string)
  default     = []
}

variable "extra_args" {
  description = "Additional arguments appended to the k3s agent command line."
  type        = list(string)
  default     = []
}

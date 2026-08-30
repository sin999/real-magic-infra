variable "ssh_user" {
  description = "Default SSH user with passwordless sudo on every node."
  type        = string
  default     = "ubuntu"
}

variable "ssh_private_key_path" {
  description = "Default path to the private key used for SSH authentication."
  type        = string
}

variable "ssh_port" {
  description = "Default SSH port on every node."
  type        = number
  default     = 22
}

variable "k3s_version" {
  description = "k3s release installed on every node, for example v1.31.5+k3s1. Empty string installs the current stable release."
  type        = string
  default     = ""
}

variable "k3s_token" {
  description = "Shared cluster token. Generated and stored in state when left null."
  type        = string
  sensitive   = true
  default     = null
}

variable "server" {
  description = "Control plane node. host is the SSH address, node_ip the address advertised inside the cluster."
  type = object({
    host             = string
    ssh_user         = optional(string)
    ssh_port         = optional(number)
    node_ip          = optional(string)
    node_external_ip = optional(string)
    labels           = optional(map(string), {})
  })
}

variable "agents" {
  description = "Worker nodes keyed by node name."
  type = map(object({
    host             = string
    ssh_user         = optional(string)
    ssh_port         = optional(number)
    node_ip          = optional(string)
    node_external_ip = optional(string)
    labels           = optional(map(string), {})
    taints           = optional(list(string), [])
  }))
  default = {}
}

variable "tls_sans" {
  description = "Extra hostnames and addresses added to the API server certificate."
  type        = list(string)
  default     = []
}

variable "disable_components" {
  description = "Bundled k3s components to disable. Set to [\"traefik\"] when bringing your own ingress controller."
  type        = list(string)
  default     = []
}

variable "taint_server" {
  description = "Keep workloads off the control plane node. Leave false on a single-server cluster with no agents."
  type        = bool
  default     = false
}

variable "server_extra_args" {
  description = "Additional arguments appended to the k3s server command line."
  type        = list(string)
  default     = []
}

variable "agent_extra_args" {
  description = "Additional arguments appended to every k3s agent command line."
  type        = list(string)
  default     = []
}

variable "kubeconfig_path" {
  description = "Local path the cluster kubeconfig is written to. Defaults to kubeconfig next to the stack directories."
  type        = string
  default     = null
}

variable "kubeconfig_api_host" {
  description = "Address written into the kubeconfig server URL. Defaults to the control plane SSH host."
  type        = string
  default     = null
}

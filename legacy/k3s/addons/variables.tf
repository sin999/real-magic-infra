variable "kubeconfig_path" {
  description = "Path to the kubeconfig produced by the cluster stack."
  type        = string
  default     = null
}

variable "enable_cert_manager" {
  description = "Install cert-manager and issue the certificates listed in var.certificates."
  type        = bool
  default     = true
}

variable "cert_manager_version" {
  description = "cert-manager chart version."
  type        = string
  default     = "v1.16.2"
}

variable "letsencrypt_email" {
  description = "Contact address of the Let's Encrypt ACME account."
  type        = string
  default     = "sin66632@gmail.com"
}

variable "cluster_issuer" {
  description = "ACME environment used by certificates that do not name one explicitly."
  type        = string
  default     = "letsencrypt-prod"

  validation {
    condition     = contains(["letsencrypt-prod", "letsencrypt-staging"], var.cluster_issuer)
    error_message = "cluster_issuer must be letsencrypt-prod or letsencrypt-staging."
  }
}

variable "ingress_class" {
  description = "Ingress class serving the ACME HTTP-01 challenge. Matches the Traefik controller bundled with k3s."
  type        = string
  default     = "traefik"
}

variable "certificate_namespace" {
  description = "Default namespace holding the issued TLS secrets. A TLS secret is only usable by an Ingress in the same namespace."
  type        = string
  default     = "default"
}

variable "certificates" {
  description = "Certificates issued right after cert-manager is up, keyed by name."
  type = map(object({
    dns_names   = list(string)
    namespace   = optional(string)
    secret_name = optional(string)
    issuer      = optional(string)
  }))
  default = {
    api = { dns_names = ["api.real-magic.net"] }
    www = { dns_names = ["www.real-magic.net"] }
  }
}

variable "cert_manager_resources" {
  description = "Memory and CPU envelope for the three cert-manager deployments on a small node."
  type = object({
    requests_cpu    = optional(string, "10m")
    requests_memory = optional(string, "48Mi")
    limits_memory   = optional(string, "128Mi")
  })
  default = {}
}

variable "enable_argocd" {
  description = "Install Argo CD. Off by default: the lean profile still needs roughly 500Mi, which does not fit next to k3s on a 2GB node."
  type        = bool
  default     = false
}

variable "argocd_version" {
  description = "Argo CD chart version."
  type        = string
  default     = "7.7.16"
}

variable "argocd_hostname" {
  description = "Hostname exposed through an ingress for the Argo CD server. No ingress is created when null."
  type        = string
  default     = null
}

variable "argocd_lean" {
  description = "Drop Dex, ApplicationSet and notifications and cap resources so Argo CD fits on a small node."
  type        = bool
  default     = true
}

variable "argocd_values" {
  description = "Extra YAML values merged into the Argo CD release."
  type        = string
  default     = ""
}

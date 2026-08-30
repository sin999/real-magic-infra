output "cluster_issuers" {
  description = "ACME ClusterIssuers available for ingress annotations."
  value       = var.enable_cert_manager ? keys(local.acme_servers) : []
}

output "certificates" {
  description = "Issued certificates mapped to the namespace and secret holding the resulting key pair."
  value = {
    for name, certificate in local.certificates : name => {
      dns_names = certificate.dns_names
      namespace = certificate.namespace
      secret    = certificate.secret_name
      issuer    = certificate.issuer
    }
  }
}

output "certificate_status_command" {
  description = "Command that shows whether the certificates have been issued."
  value       = var.enable_cert_manager ? "kubectl --kubeconfig ${local.kubeconfig_path} get certificate -A" : null
}

output "argocd_initial_password_command" {
  description = "Command that prints the generated Argo CD admin password."
  value       = var.enable_argocd ? "kubectl --kubeconfig ${local.kubeconfig_path} -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d" : null
}

output "argocd_url" {
  description = "URL of the Argo CD server when an ingress hostname is configured."
  value       = var.enable_argocd && var.argocd_hostname != null ? "https://${var.argocd_hostname}" : null
}

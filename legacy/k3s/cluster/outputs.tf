output "api_endpoint" {
  description = "Kubernetes API endpoint of the cluster."
  value       = "https://${local.kubeconfig_api_host}:6443"
}

output "kubeconfig_path" {
  description = "Local path of the generated kubeconfig, consumed by the addons stack."
  value       = local.kubeconfig_path
  depends_on  = [terraform_data.kubeconfig]
}

output "k3s_token" {
  description = "Shared cluster token used by agents to join."
  value       = local.k3s_token
  sensitive   = true
}

output "server_host" {
  description = "SSH address of the control plane node."
  value       = var.server.host
}

output "agent_hosts" {
  description = "SSH addresses of the worker nodes keyed by node name."
  value       = { for name, agent in var.agents : name => agent.host }
}

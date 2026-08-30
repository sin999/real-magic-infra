output "id" {
  description = "Identifier of the installed server node, usable as a dependency anchor for agents."
  value       = terraform_data.server.id
}

output "api_endpoint" {
  description = "URL agents use to register with the control plane."
  value       = "https://${coalesce(var.node_ip, var.host)}:6443"
}

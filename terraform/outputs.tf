output "host" {
  description = "Address of the Docker host."
  value       = var.host
}

output "domains" {
  description = "Domains Caddy serves and holds certificates for."
  value       = local.domains
}

output "urls" {
  description = "Public URLs of the configured sites."
  value       = { for name, site in var.sites : name => "https://${site.domain}" }
}

output "stack_dir" {
  description = "Directory on the host holding compose.yaml and Caddyfile."
  value       = var.stack_dir
}

output "certificate_status_command" {
  description = "Command that lists the certificates Caddy has obtained."
  value       = "ssh ${var.ssh_user}@${var.host} 'sudo docker exec caddy find /data/caddy/certificates -name \"*.crt\"'"
}

output "logs_command" {
  description = "Command that tails the Caddy log, including ACME failures."
  value       = "ssh ${var.ssh_user}@${var.host} 'cd ${var.stack_dir} && sudo docker compose logs -f caddy'"
}

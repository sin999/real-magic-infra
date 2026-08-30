locals {
  k3s_token           = coalesce(var.k3s_token, random_password.k3s_token.result)
  kubeconfig_api_host = coalesce(var.kubeconfig_api_host, var.server.host)
  kubeconfig_path     = abspath(coalesce(var.kubeconfig_path, "${path.root}/../kubeconfig"))
}

resource "random_password" "k3s_token" {
  length  = 48
  special = false
}

module "server" {
  source = "../modules/k3s-server"

  host                 = var.server.host
  ssh_user             = coalesce(var.server.ssh_user, var.ssh_user)
  ssh_port             = coalesce(var.server.ssh_port, var.ssh_port)
  ssh_private_key_path = var.ssh_private_key_path

  k3s_version        = var.k3s_version
  k3s_token          = local.k3s_token
  node_ip            = var.server.node_ip
  node_external_ip   = var.server.node_external_ip
  node_labels        = var.server.labels
  tls_sans           = distinct(concat([var.server.host, local.kubeconfig_api_host], var.tls_sans))
  disable_components = var.disable_components
  taint_server       = var.taint_server
  extra_args         = var.server_extra_args
}

module "agents" {
  source   = "../modules/k3s-agent"
  for_each = var.agents

  host                 = each.value.host
  ssh_user             = coalesce(each.value.ssh_user, var.ssh_user)
  ssh_port             = coalesce(each.value.ssh_port, var.ssh_port)
  ssh_private_key_path = var.ssh_private_key_path

  k3s_version      = var.k3s_version
  k3s_token        = local.k3s_token
  server_url       = module.server.api_endpoint
  node_ip          = each.value.node_ip
  node_external_ip = each.value.node_external_ip
  node_labels      = merge({ "node.kubernetes.io/instance" = each.key }, each.value.labels)
  node_taints      = each.value.taints
  extra_args       = var.agent_extra_args
}

resource "terraform_data" "kubeconfig" {
  triggers_replace = {
    server_id = module.server.id
    path      = local.kubeconfig_path
    api_host  = local.kubeconfig_api_host
  }

  provisioner "local-exec" {
    interpreter = ["/usr/bin/env", "bash"]
    command     = "${path.module}/scripts/fetch_kubeconfig.sh"

    environment = {
      SSH_HOST     = var.server.host
      SSH_USER     = coalesce(var.server.ssh_user, var.ssh_user)
      SSH_PORT     = tostring(coalesce(var.server.ssh_port, var.ssh_port))
      SSH_KEY      = pathexpand(var.ssh_private_key_path)
      API_HOST     = local.kubeconfig_api_host
      OUTPUT_PATH  = local.kubeconfig_path
      CLUSTER_NAME = "k3s"
    }
  }

  provisioner "local-exec" {
    when       = destroy
    on_failure = continue
    command    = "rm -f '${self.triggers_replace.path}'"
  }
}

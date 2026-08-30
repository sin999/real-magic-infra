locals {
  server_args = concat(
    var.node_ip != null ? ["--node-ip", var.node_ip] : [],
    var.node_external_ip != null ? ["--node-external-ip", var.node_external_ip] : [],
    flatten([for san in var.tls_sans : ["--tls-san", san]]),
    flatten([for component in var.disable_components : ["--disable", component]]),
    flatten([for key, value in var.node_labels : ["--node-label", "${key}=${value}"]]),
    var.taint_server ? ["--node-taint", "CriticalAddonsOnly=true:NoExecute"] : [],
    var.extra_args,
  )

  install_command = join(" ", concat(
    ["curl -sfL https://get.k3s.io |"],
    var.k3s_version != "" ? ["INSTALL_K3S_VERSION='${var.k3s_version}'"] : [],
    ["K3S_TOKEN=\"$K3S_TOKEN\"", "sh -s -", "server"],
    [for arg in local.server_args : "'${arg}'"],
  ))
}

resource "terraform_data" "server" {
  input = {
    host                 = var.host
    ssh_user             = var.ssh_user
    ssh_private_key_path = var.ssh_private_key_path
    ssh_port             = var.ssh_port
  }

  triggers_replace = {
    host        = var.host
    k3s_version = var.k3s_version
    server_args = join(" ", local.server_args)
  }

  provisioner "remote-exec" {
    connection {
      type        = "ssh"
      host        = var.host
      user        = var.ssh_user
      port        = var.ssh_port
      private_key = file(pathexpand(var.ssh_private_key_path))
    }

    inline = [
      "set -eu",
      "export DEBIAN_FRONTEND=noninteractive",
      "sudo -n true",
      "if ! command -v curl >/dev/null 2>&1; then sudo -E apt-get update -qq && sudo -E apt-get install -y -qq curl; fi",
      "export K3S_TOKEN='${var.k3s_token}'",
      local.install_command,
      "sudo systemctl enable --now k3s",
      "for i in $(seq 1 60); do sudo k3s kubectl get --raw /readyz >/dev/null 2>&1 && break; sleep 5; done",
      "sudo k3s kubectl get --raw /readyz >/dev/null",
    ]
  }

  provisioner "remote-exec" {
    when       = destroy
    on_failure = continue

    connection {
      type        = "ssh"
      host        = self.input.host
      user        = self.input.ssh_user
      port        = self.input.ssh_port
      private_key = file(pathexpand(self.input.ssh_private_key_path))
    }

    inline = [
      "if [ -x /usr/local/bin/k3s-uninstall.sh ]; then sudo /usr/local/bin/k3s-uninstall.sh; fi",
    ]
  }
}

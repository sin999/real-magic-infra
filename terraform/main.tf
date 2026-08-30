locals {
  caddyfile = templatefile("${path.module}/templates/Caddyfile.tftpl", {
    acme_email   = var.acme_email
    acme_staging = var.acme_staging
    sites        = values(var.sites)
  })

  compose_file = templatefile("${path.module}/templates/compose.yaml.tftpl", {
    stack_name         = var.stack_name
    caddy_image        = var.caddy_image
    caddy_memory_limit = var.caddy_memory_limit
  })

  daemon_json = templatefile("${path.module}/templates/daemon.json.tftpl", {
    log_max_size = var.docker_log_max_size
    log_max_file = tostring(var.docker_log_max_file)
  })

  domains = [for site in values(var.sites) : site.domain]
}

resource "terraform_data" "host" {
  input = {
    host                 = var.host
    ssh_user             = var.ssh_user
    ssh_private_key_path = var.ssh_private_key_path
    ssh_port             = var.ssh_port
  }

  triggers_replace = {
    host        = var.host
    daemon_json = local.daemon_json
    swap        = "${var.swap_size_mb}:${var.swappiness}"
  }

  provisioner "file" {
    connection {
      type        = "ssh"
      host        = var.host
      user        = var.ssh_user
      port        = var.ssh_port
      private_key = file(pathexpand(var.ssh_private_key_path))
    }

    content     = local.daemon_json
    destination = "/tmp/docker-daemon.json"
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
      "if ! command -v docker >/dev/null 2>&1; then curl -fsSL https://get.docker.com | sudo -E sh; fi",
      "docker compose version >/dev/null",
      "sudo usermod -aG docker ${var.ssh_user}",
      "sudo mkdir -p /etc/docker",
      "sudo install -m 0644 /tmp/docker-daemon.json /etc/docker/daemon.json",
      "rm -f /tmp/docker-daemon.json",
      "sudo systemctl enable --now docker",
      "sudo systemctl restart docker",
      var.swap_size_mb > 0 ? "if ! sudo swapon --show | grep -q /swapfile; then sudo fallocate -l ${var.swap_size_mb}M /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile && echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab >/dev/null; fi" : "true",
      "echo 'vm.swappiness=${var.swappiness}' | sudo tee /etc/sysctl.d/99-swappiness.conf >/dev/null",
      "sudo sysctl -q -p /etc/sysctl.d/99-swappiness.conf",
      "sudo mkdir -p ${var.stack_dir}",
      "sudo chown ${var.ssh_user}: ${var.stack_dir}",
    ]
  }
}

resource "terraform_data" "stack" {
  input = {
    host                 = var.host
    ssh_user             = var.ssh_user
    ssh_private_key_path = var.ssh_private_key_path
    ssh_port             = var.ssh_port
    stack_dir            = var.stack_dir
  }

  triggers_replace = {
    host      = var.host
    stack_dir = var.stack_dir
    caddyfile = local.caddyfile
    compose   = local.compose_file
  }

  provisioner "file" {
    connection {
      type        = "ssh"
      host        = var.host
      user        = var.ssh_user
      port        = var.ssh_port
      private_key = file(pathexpand(var.ssh_private_key_path))
    }

    content     = local.compose_file
    destination = "${var.stack_dir}/compose.yaml"
  }

  provisioner "file" {
    connection {
      type        = "ssh"
      host        = var.host
      user        = var.ssh_user
      port        = var.ssh_port
      private_key = file(pathexpand(var.ssh_private_key_path))
    }

    content     = local.caddyfile
    destination = "${var.stack_dir}/Caddyfile"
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
      "cd ${var.stack_dir}",
      "sudo docker compose pull --quiet",
      "sudo docker compose up -d --remove-orphans",
      "for i in $(seq 1 30); do sudo docker compose ps --status running --quiet caddy | grep -q . && break; sleep 2; done",
      "sudo docker compose ps --status running --quiet caddy | grep -q .",
      "for domain in ${join(" ", local.domains)}; do issued=0; for i in $(seq 1 60); do if sudo docker compose exec -T caddy sh -c \"ls /data/caddy/certificates/*/$domain/$domain.crt\" >/dev/null 2>&1; then issued=1; break; fi; sleep 5; done; if [ \"$issued\" -eq 0 ]; then echo \"no certificate for $domain: check that its A record points here and that ports 80 and 443 are reachable\" >&2; exit 1; fi; done",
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
      "if [ -f ${self.input.stack_dir}/compose.yaml ]; then cd ${self.input.stack_dir} && sudo docker compose down --remove-orphans; fi",
    ]
  }

  depends_on = [terraform_data.host]
}

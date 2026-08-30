locals {
  kubeconfig_path = abspath(pathexpand(coalesce(var.kubeconfig_path, "${path.root}/../kubeconfig")))

  acme_servers = {
    letsencrypt-prod    = "https://acme-v02.api.letsencrypt.org/directory"
    letsencrypt-staging = "https://acme-staging-v02.api.letsencrypt.org/directory"
  }

  certificates = var.enable_cert_manager ? {
    for name, certificate in var.certificates : name => {
      dns_names   = certificate.dns_names
      namespace   = coalesce(certificate.namespace, var.certificate_namespace)
      secret_name = coalesce(certificate.secret_name, "${name}-tls")
      issuer      = coalesce(certificate.issuer, var.cluster_issuer)
    }
  } : {}

  certificate_namespaces = toset([
    for certificate in local.certificates : certificate.namespace
    if !contains(["default", "kube-system", "kube-public", "cert-manager"], certificate.namespace)
  ])
}

resource "helm_release" "cert_manager" {
  count = var.enable_cert_manager ? 1 : 0

  name             = "cert-manager"
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  version          = var.cert_manager_version
  namespace        = "cert-manager"
  create_namespace = true
  atomic           = true
  wait             = true
  timeout          = 600

  values = [
    yamlencode({
      crds = { enabled = true }
      resources = {
        requests = {
          cpu    = var.cert_manager_resources.requests_cpu
          memory = var.cert_manager_resources.requests_memory
        }
        limits = { memory = var.cert_manager_resources.limits_memory }
      }
      webhook = {
        resources = {
          requests = {
            cpu    = var.cert_manager_resources.requests_cpu
            memory = var.cert_manager_resources.requests_memory
          }
          limits = { memory = var.cert_manager_resources.limits_memory }
        }
      }
      cainjector = {
        resources = {
          requests = {
            cpu    = var.cert_manager_resources.requests_cpu
            memory = var.cert_manager_resources.requests_memory
          }
          limits = { memory = var.cert_manager_resources.limits_memory }
        }
      }
    })
  ]

  lifecycle {
    precondition {
      condition     = var.letsencrypt_email != null && var.letsencrypt_email != ""
      error_message = "letsencrypt_email must be set when enable_cert_manager is true."
    }
  }
}

resource "kubectl_manifest" "cluster_issuer" {
  for_each = var.enable_cert_manager ? local.acme_servers : {}

  yaml_body = yamlencode({
    apiVersion = "cert-manager.io/v1"
    kind       = "ClusterIssuer"
    metadata   = { name = each.key }
    spec = {
      acme = {
        server              = each.value
        email               = var.letsencrypt_email
        privateKeySecretRef = { name = "${each.key}-account-key" }
        solvers = [
          { http01 = { ingress = { class = var.ingress_class } } }
        ]
      }
    }
  })

  wait_for_rollout = false

  depends_on = [helm_release.cert_manager]
}

resource "kubernetes_namespace" "certificates" {
  for_each = local.certificate_namespaces

  metadata {
    name = each.value
  }
}

resource "kubectl_manifest" "certificate" {
  for_each = local.certificates

  yaml_body = yamlencode({
    apiVersion = "cert-manager.io/v1"
    kind       = "Certificate"
    metadata = {
      name      = each.key
      namespace = each.value.namespace
    }
    spec = {
      secretName = each.value.secret_name
      dnsNames   = each.value.dns_names
      issuerRef = {
        name = each.value.issuer
        kind = "ClusterIssuer"
      }
    }
  })

  wait_for_rollout = false

  depends_on = [
    kubectl_manifest.cluster_issuer,
    kubernetes_namespace.certificates,
  ]
}

resource "helm_release" "argocd" {
  count = var.enable_argocd ? 1 : 0

  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_version
  namespace        = "argocd"
  create_namespace = true
  atomic           = true
  wait             = true
  timeout          = 900

  values = compact([
    var.argocd_lean ? yamlencode({
      dex            = { enabled = false }
      applicationSet = { enabled = false }
      notifications  = { enabled = false }
      controller = {
        resources = {
          requests = { cpu = "50m", memory = "192Mi" }
          limits   = { memory = "384Mi" }
        }
      }
      repoServer = {
        resources = {
          requests = { cpu = "25m", memory = "96Mi" }
          limits   = { memory = "256Mi" }
        }
      }
      server = {
        resources = {
          requests = { cpu = "25m", memory = "64Mi" }
          limits   = { memory = "192Mi" }
        }
      }
      redis = {
        resources = {
          requests = { cpu = "25m", memory = "48Mi" }
          limits   = { memory = "128Mi" }
        }
      }
    }) : "",
    var.argocd_hostname != null ? yamlencode({
      server = {
        ingress = {
          enabled          = true
          ingressClassName = var.ingress_class
          hostname         = var.argocd_hostname
          annotations = var.enable_cert_manager ? {
            "cert-manager.io/cluster-issuer" = var.cluster_issuer
          } : {}
          tls = var.enable_cert_manager
        }
      }
    }) : "",
    var.argocd_values,
  ])

  depends_on = [kubectl_manifest.cluster_issuer]
}

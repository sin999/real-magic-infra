#!/usr/bin/env bash
set -euo pipefail

: "${SSH_HOST:?}" "${SSH_USER:?}" "${SSH_PORT:?}" "${API_HOST:?}" "${OUTPUT_PATH:?}"
CLUSTER_NAME="${CLUSTER_NAME:-k3s}"

ssh_opts=(-o BatchMode=yes -o StrictHostKeyChecking=accept-new -p "${SSH_PORT}")
if [ -n "${SSH_KEY:-}" ]; then
  ssh_opts+=(-i "${SSH_KEY}")
fi

kubeconfig=$(ssh "${ssh_opts[@]}" "${SSH_USER}@${SSH_HOST}" "sudo cat /etc/rancher/k3s/k3s.yaml")

kubeconfig=${kubeconfig//127.0.0.1/${API_HOST}}
kubeconfig=${kubeconfig//default/${CLUSTER_NAME}}

mkdir -p "$(dirname "${OUTPUT_PATH}")"
umask 077
printf '%s\n' "${kubeconfig}" > "${OUTPUT_PATH}"

echo "kubeconfig written to ${OUTPUT_PATH}"

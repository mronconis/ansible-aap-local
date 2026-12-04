#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/load-env.sh"

export KIND_EXPERIMENTAL_PROVIDER=podman
kubectl config use-context "kind-${CLUSTER_NAME}" >/dev/null

CR="${ROOT_DIR}/config/aap/ansible-automation-platform.yaml"
TMP_CR="$(mktemp)"
trap 'rm -f "${TMP_CR}"' EXIT

sed \
  -e "s/namespace: aap$/namespace: ${NAMESPACE}/" \
  -e "s/nodeport_port: 30080/nodeport_port: ${AAP_HOST_PORT}/" \
  "${CR}" > "${TMP_CR}"

echo "==> Applico AnsibleAutomationPlatform CR (AAP ${AAP_BUNDLE_TAG})"
kubectl apply -f "${TMP_CR}"
echo "==> CR applicato. Usa 'make wait' / 'make status'."

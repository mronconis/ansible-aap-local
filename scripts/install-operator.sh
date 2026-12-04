#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/load-env.sh"

export KIND_EXPERIMENTAL_PROVIDER=podman
kubectl config use-context "kind-${CLUSTER_NAME}" >/dev/null

BUNDLE="${AAP_BUNDLE_IMAGE}:${AAP_BUNDLE_TAG}"

if kubectl -n "${NAMESPACE}" get csv 2>/dev/null | grep -qiE 'ansible-automation-platform|aap-operator'; then
  PHASE="$(kubectl -n "${NAMESPACE}" get csv -o jsonpath='{.items[0].status.phase}' 2>/dev/null || true)"
  if [[ "${PHASE}" == "Succeeded" ]]; then
    echo "==> AAP Operator già installato (CSV=${PHASE})"
    kubectl -n "${NAMESPACE}" get csv
    exit 0
  fi
fi

echo "==> Pull bundle ${BUNDLE}"
if [[ "$(uname -s)" == "Darwin" && "$(uname -m)" == "arm64" ]]; then
  podman pull --arch amd64 "${BUNDLE}"
else
  podman pull "${BUNDLE}"
fi

echo "==> Installazione AAP Operator (operator-sdk run bundle)"
set +e
operator-sdk run bundle "${BUNDLE}" \
  --namespace "${NAMESPACE}" \
  --timeout 15m \
  --security-context-config restricted \
  --pull-secret-name redhat-operators-pull-secret \
  --install-mode OwnNamespace
RC=$?
if [[ ${RC} -ne 0 ]]; then
  echo "    Retry senza --security-context-config..."
  operator-sdk run bundle "${BUNDLE}" \
    --namespace "${NAMESPACE}" \
    --timeout 15m \
    --pull-secret-name redhat-operators-pull-secret \
    --install-mode OwnNamespace
  RC=$?
fi
set -e
if [[ ${RC} -ne 0 ]]; then
  echo "ERRORE: operator-sdk run bundle fallito" >&2
  exit "${RC}"
fi

echo "==> Attendo CSV Succeeded"
for _ in $(seq 1 90); do
  PHASE="$(kubectl -n "${NAMESPACE}" get csv -o jsonpath='{.items[0].status.phase}' 2>/dev/null || true)"
  if [[ "${PHASE}" == "Succeeded" ]]; then
    echo "==> Operator pronto (CSV=${PHASE})"
    kubectl -n "${NAMESPACE}" get csv
    exit 0
  fi
  sleep 10
done

echo "ERRORE: CSV non in stato Succeeded" >&2
kubectl -n "${NAMESPACE}" get csv || true
kubectl -n "${NAMESPACE}" get pods || true
exit 1

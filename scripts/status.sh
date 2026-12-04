#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/load-env.sh"

export KIND_EXPERIMENTAL_PROVIDER=podman

echo "=============================================="
echo " AAP ${AAP_BUNDLE_TAG} locale — stato"
echo "=============================================="

if ! kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
  echo "Cluster kind '${CLUSTER_NAME}' non trovato."
  exit 0
fi

kubectl config use-context "kind-${CLUSTER_NAME}" >/dev/null 2>&1 || true

echo
echo "-- Cluster --"
kubectl get nodes -o wide 2>/dev/null || true

echo
echo "-- Namespace ${NAMESPACE} — pods --"
kubectl -n "${NAMESPACE}" get pods -o wide 2>/dev/null || true

echo
echo "-- CSV / Operator --"
kubectl -n "${NAMESPACE}" get csv 2>/dev/null || true

echo
echo "-- AnsibleAutomationPlatform --"
kubectl -n "${NAMESPACE}" get ansibleautomationplatform 2>/dev/null || true

echo
echo "-- Services --"
kubectl -n "${NAMESPACE}" get svc 2>/dev/null || true

PASSWORD=""
SECRET_NAME="$(kubectl -n "${NAMESPACE}" get secrets -o name 2>/dev/null | grep -i 'admin-password' | head -1 | cut -d/ -f2 || true)"
if [[ -n "${SECRET_NAME}" ]]; then
  PASSWORD="$(kubectl -n "${NAMESPACE}" get secret "${SECRET_NAME}" -o jsonpath='{.data.password}' 2>/dev/null | base64 --decode || true)"
fi

echo
echo "-- Accesso UI --"
echo "  URL:      https://localhost:${AAP_HOST_PORT}"
echo "  URL alt:  http://localhost:${AAP_HOST_PORT}"
echo "  User:     admin"
if [[ -n "${PASSWORD}" ]]; then
  echo "  Password: ${PASSWORD}"
  echo "  Secret:   ${SECRET_NAME}"
else
  echo "  Password: (secret admin-password non ancora disponibile)"
fi
echo "  Target:   AAP ${AAP_BUNDLE_TAG} (Controller 4.7.x)"
echo "=============================================="

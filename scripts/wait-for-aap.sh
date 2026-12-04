#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/load-env.sh"

export KIND_EXPERIMENTAL_PROVIDER=podman
kubectl config use-context "kind-${CLUSTER_NAME}" >/dev/null

TIMEOUT_SEC="${WAIT_TIMEOUT:-2400}"
DEADLINE=$((SECONDS + TIMEOUT_SEC))

echo "==> Attendo AAP in ${NAMESPACE} (timeout ${TIMEOUT_SEC}s)"

aap_ready() {
  if ! kubectl -n "${NAMESPACE}" get ansibleautomationplatform aap >/dev/null 2>&1; then
    return 1
  fi

  if ! kubectl -n "${NAMESPACE}" get secret aap-admin-password >/dev/null 2>&1; then
    return 1
  fi

  # Servizio gateway NodePort
  local np
  np="$(kubectl -n "${NAMESPACE}" get svc aap -o jsonpath='{.spec.type}' 2>/dev/null || true)"
  [[ "${np}" == "NodePort" || "${np}" == "LoadBalancer" ]] || return 1

  # Pod applicativi (non solo operator): web/gateway/controller
  local app_pods
  app_pods="$(kubectl -n "${NAMESPACE}" get pods --no-headers 2>/dev/null \
    | grep -vE 'operator-controller-manager|platform-operator-bundle|Completed' \
    | grep -E 'gateway|controller|web|task|aap-' || true)"
  [[ -n "${app_pods}" ]] || return 1

  # Almeno postgres + redis + un componente UI/gateway Running e Ready
  local pg redis gw
  pg="$(kubectl -n "${NAMESPACE}" get pods -l app.kubernetes.io/name=aap-postgres-15 \
    -o jsonpath='{.items[0].status.phase}' 2>/dev/null || true)"
  # fallback nomi comuni
  if [[ "${pg}" != "Running" ]]; then
    pg="$(kubectl -n "${NAMESPACE}" get pods --no-headers 2>/dev/null | awk '/postgres/ && /Running/ {print "Running"; exit}')"
  fi
  redis="$(kubectl -n "${NAMESPACE}" get pods --no-headers 2>/dev/null | awk '/redis/ && /1\/1/ {print "ok"; exit}')"

  # Gateway o controller web ready (READY x/x)
  gw="$(kubectl -n "${NAMESPACE}" get pods --no-headers 2>/dev/null \
    | grep -vE 'operator|bundle|Completed|postgres|redis' \
    | awk '$2 ~ /^([1-9][0-9]*)\/\1$/ && $3=="Running" {print; exit}')"

  [[ "${pg}" == "Running" || -n "${pg}" ]] || return 1
  [[ -n "${redis}" ]] || return 1
  [[ -n "${gw}" ]] || return 1

  # Niente ImagePull/CrashLoop sui pod app
  local bad
  bad="$(kubectl -n "${NAMESPACE}" get pods --no-headers 2>/dev/null \
    | grep -vE 'Completed|Succeeded' \
    | grep -E 'CrashLoop|ImagePull|ErrImage|CreateContainerError|Init:' || true)"
  [[ -z "${bad}" ]] || return 1

  return 0
}

while (( SECONDS < DEADLINE )); do
  if aap_ready; then
    echo "==> AAP pronto"
    exit 0
  fi
  echo "  In corso..."
  kubectl -n "${NAMESPACE}" get pods 2>/dev/null || true
  sleep 20
done

echo "ERRORE: timeout in attesa di AAP" >&2
kubectl -n "${NAMESPACE}" get pods || true
kubectl -n "${NAMESPACE}" get ansibleautomationplatform aap -o yaml 2>/dev/null | tail -n 100 || true
exit 1

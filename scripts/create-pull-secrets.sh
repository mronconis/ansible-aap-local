#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/load-env.sh"

export KIND_EXPERIMENTAL_PROVIDER=podman
kubectl config use-context "kind-${CLUSTER_NAME}" >/dev/null

AUTH_FILE=""
for candidate in \
  "${XDG_RUNTIME_DIR:-}/containers/auth.json" \
  "${HOME}/.config/containers/auth.json" \
  "${HOME}/.docker/config.json"; do
  if [[ -n "${candidate}" && -f "${candidate}" ]]; then
    AUTH_FILE="${candidate}"
    break
  fi
done

if [[ -z "${AUTH_FILE}" ]]; then
  echo "ERRORE: auth.json non trovato. Esegui: podman login registry.redhat.io" >&2
  exit 1
fi

TMP_DOCKER_CFG="$(mktemp)"
trap 'rm -f "${TMP_DOCKER_CFG}"' EXIT
if jq -e '.auths' "${AUTH_FILE}" >/dev/null 2>&1; then
  jq '{auths: .auths}' "${AUTH_FILE}" > "${TMP_DOCKER_CFG}"
else
  cp "${AUTH_FILE}" "${TMP_DOCKER_CFG}"
fi

echo "==> Namespace ${NAMESPACE}"
kubectl get ns "${NAMESPACE}" >/dev/null 2>&1 || kubectl create namespace "${NAMESPACE}"

create_or_replace_secret() {
  local name="$1"
  local ns="$2"
  kubectl -n "${ns}" create secret generic "${name}" \
    --type=kubernetes.io/dockerconfigjson \
    --from-file=.dockerconfigjson="${TMP_DOCKER_CFG}" \
    --dry-run=client -o yaml | kubectl apply -f -
}

echo "==> Pull secret in ${NAMESPACE} e olm"
create_or_replace_secret redhat-operators-pull-secret "${NAMESPACE}"
create_or_replace_secret rhregistry olm

kubectl -n "${NAMESPACE}" patch serviceaccount default --type=merge \
  -p '{"imagePullSecrets":[{"name":"redhat-operators-pull-secret"}]}' || true
kubectl -n olm patch serviceaccount default --type=merge \
  -p '{"imagePullSecrets":[{"name":"rhregistry"}]}' || true

AUTH_B64="$(jq -r '.auths["registry.redhat.io"].auth // .auths["https://registry.redhat.io/v1/"].auth // empty' "${AUTH_FILE}")"
if [[ -n "${AUTH_B64}" && "${AUTH_B64}" != "null" ]]; then
  DECODED="$(printf '%s' "${AUTH_B64}" | base64 --decode)"
  EE_USER="${DECODED%%:*}"
  EE_PASS="${DECODED#*:}"
  kubectl -n "${NAMESPACE}" create secret generic redhat-ee-pull-credentials \
    --from-literal=username="${EE_USER}" \
    --from-literal=password="${EE_PASS}" \
    --from-literal=url="registry.redhat.io" \
    --dry-run=client -o yaml | kubectl apply -f -
fi

echo "==> Pull secret pronti"

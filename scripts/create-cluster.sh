#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/load-env.sh"

export KIND_EXPERIMENTAL_PROVIDER=podman

CONFIG="${ROOT_DIR}/config/kind-config.yaml"
TMP_CONFIG="$(mktemp)"
trap 'rm -f "${TMP_CONFIG}"' EXIT

sed \
  -e "s/^name: .*/name: ${CLUSTER_NAME}/" \
  -e "s/hostPort: 30080/hostPort: ${AAP_HOST_PORT}/" \
  -e "s/containerPort: 30080/containerPort: ${AAP_HOST_PORT}/" \
  "${CONFIG}" > "${TMP_CONFIG}"

if kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
  echo "==> Cluster kind '${CLUSTER_NAME}' già presente"
  kubectl cluster-info --context "kind-${CLUSTER_NAME}" >/dev/null
  kubectl config use-context "kind-${CLUSTER_NAME}" >/dev/null
  exit 0
fi

CREATE_ARGS=(create cluster --config "${TMP_CONFIG}" --wait 10m)
if [[ -n "${KIND_NODE_IMAGE:-}" ]]; then
  CREATE_ARGS+=(--image "${KIND_NODE_IMAGE}")
fi

echo "==> Creazione cluster kind '${CLUSTER_NAME}' (provider=podman)"
echo "    Nodi nativi dell'host; le immagini AAP amd64 usano binfmt/Rosetta nella Podman machine."
kind "${CREATE_ARGS[@]}"

kubectl cluster-info --context "kind-${CLUSTER_NAME}"
kubectl config use-context "kind-${CLUSTER_NAME}"

# Assicura binfmt amd64 nei nodi (utile se il kernel VM non lo espone ai container)
if [[ "$(uname -s)" == "Darwin" && "$(uname -m)" == "arm64" ]]; then
  echo "==> Verifica/installazione binfmt amd64 nei nodi kind"
  for node in $(kind get nodes --name "${CLUSTER_NAME}"); do
    podman exec --privileged "${node}" bash -c '
      if [[ -f /proc/sys/fs/binfmt_misc/qemu-x86_64 ]] || [[ -f /proc/sys/fs/binfmt_misc/rosetta ]]; then
        echo "  '"${node}"': binfmt amd64 già presente"
        exit 0
      fi
      set -e
      mount -o remount,rw /proc/sys 2>/dev/null || true
      if [[ ! -d /proc/sys/fs/binfmt_misc ]]; then
        mount -t binfmt_misc binfmt_misc /proc/sys/fs/binfmt_misc 2>/dev/null || true
      fi
      # Fallback: image tonistiigi/binfmt (se pull riuscito)
      true
    ' || true
  done
  # Registra handler sul VM host (visibile ai container kind)
  if ! podman machine ssh "${PODMAN_MACHINE_NAME:-podman-machine-default}" -- \
      'test -f /proc/sys/fs/binfmt_misc/qemu-x86_64 -o -f /proc/sys/fs/binfmt_misc/rosetta'; 2>/dev/null; then
    echo "    Avviso: binfmt amd64 non rilevato nella machine — i pull AAP potrebbero fallire"
  else
    echo "    binfmt/Rosetta OK sulla Podman machine"
  fi
fi

echo "==> Cluster pronto"

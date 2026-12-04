#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/load-env.sh"

MACHINE_NAME="${PODMAN_MACHINE_NAME:-podman-machine-default}"

echo "==> Configurazione Podman machine (${MACHINE_NAME})"
echo "    cpus=${PODMAN_CPUS} memory=${PODMAN_MEMORY}Mi disk=${PODMAN_DISK}Gi rootful=true"

exists=false
if podman machine list --format '{{.Name}}' 2>/dev/null | grep -qx "${MACHINE_NAME}"; then
  exists=true
fi

if [[ "${exists}" == "false" ]]; then
  INIT_ARGS=(--rootful --cpus "${PODMAN_CPUS}" --memory "${PODMAN_MEMORY}" --disk-size "${PODMAN_DISK}")
  if [[ "$(uname -s)" == "Darwin" && "$(uname -m)" == "arm64" ]] \
    && podman machine init --help 2>&1 | grep -q -- '--rosetta'; then
    INIT_ARGS+=(--rosetta)
    echo "    Abilito Rosetta (immagini AAP amd64)"
  fi
  podman machine init "${INIT_ARGS[@]}" "${MACHINE_NAME}"
fi

# Se la machine è già running, non la riavviare: basta la connection rootful.
is_running() {
  podman machine list 2>/dev/null | awk -v n="${MACHINE_NAME}" 'NR>1 && $1==n && /Currently running|running|true/ {found=1} END{exit !found}'
}

if ! is_running; then
  podman machine start "${MACHINE_NAME}"
fi

# Preferisci sempre la socket root (necessaria per kind)
if podman system connection list --format '{{.Name}}' 2>/dev/null | grep -q "${MACHINE_NAME}-root"; then
  podman system connection default "${MACHINE_NAME}-root"
  echo "    Connection default → ${MACHINE_NAME}-root"
fi

ROOTLESS="$(podman info --format '{{.Host.Security.Rootless}}')"
if [[ "${ROOTLESS}" == "true" ]]; then
  echo "ERRORE: Podman è ancora rootless dopo lo switch alla connection -root." >&2
  echo "Prova: podman system connection default ${MACHINE_NAME}-root" >&2
  exit 1
fi

echo "==> Podman machine pronta (rootless=${ROOTLESS}, running=yes)"


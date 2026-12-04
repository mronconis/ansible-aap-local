#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/load-env.sh"

need() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "ERRORE: manca il binario richiesto: $1" >&2
    exit 1
  fi
  echo "  OK  $1 ($(command -v "$1"))"
}

echo "==> Verifica prerequisiti (AAP ${AAP_BUNDLE_TAG})"
need podman
need kind
need kubectl
need curl
need jq

ARCH="$(uname -m)"
OS="$(uname -s)"
echo "  Host: ${OS}/${ARCH}"

if [[ "${OS}" == "Darwin" && "${ARCH}" == "arm64" ]]; then
  echo "  Nota: immagini AAP amd64 → kind node amd64 + Rosetta"
fi

if ! podman info >/dev/null 2>&1; then
  echo "  Avviso: podman non risponde; verrà avviato al target 'podman'."
else
  echo "  Podman rootless: $(podman info --format '{{.Host.Security.Rootless}}')"
fi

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
  echo "ERRORE: nessun auth.json. Esegui: podman login registry.redhat.io" >&2
  exit 1
fi

if ! jq -e '.auths["registry.redhat.io"] // .auths["https://registry.redhat.io/v1/"] // empty' "${AUTH_FILE}" >/dev/null 2>&1; then
  echo "ERRORE: login a registry.redhat.io mancante." >&2
  echo "Esegui: podman login registry.redhat.io" >&2
  exit 1
fi

echo "  OK  registry.redhat.io (${AUTH_FILE})"
echo "==> Prerequisiti OK"

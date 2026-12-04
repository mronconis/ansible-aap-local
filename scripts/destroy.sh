#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/load-env.sh"

export KIND_EXPERIMENTAL_PROVIDER=podman

echo "==> Eliminazione cluster kind '${CLUSTER_NAME}'"
if kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
  kind delete cluster --name "${CLUSTER_NAME}"
else
  echo "    Nessun cluster '${CLUSTER_NAME}' da eliminare"
fi

# Cleanup eventuale cluster AWX legacy dallo setup precedente
if kind get clusters 2>/dev/null | grep -qx "awx"; then
  echo "==> Eliminazione cluster legacy 'awx'"
  kind delete cluster --name awx
fi

echo "==> Cleanup completato"

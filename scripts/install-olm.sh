#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/load-env.sh"

export KIND_EXPERIMENTAL_PROVIDER=podman
kubectl config use-context "kind-${CLUSTER_NAME}" >/dev/null

if kubectl get ns olm >/dev/null 2>&1; then
  echo "==> OLM già installato"
else
  echo "==> Installazione OLM ${OLM_VERSION}"
  curl -sL "https://github.com/operator-framework/operator-lifecycle-manager/releases/download/${OLM_VERSION}/install.sh" \
    | bash -s "${OLM_VERSION}"
fi

echo "==> Attendo OLM"
kubectl -n olm rollout status deployment/olm-operator --timeout=300s
kubectl -n olm rollout status deployment/catalog-operator --timeout=300s
kubectl -n olm rollout status deployment/packageserver --timeout=300s
# CatalogSource pod (nome cambia al recreate): attendi almeno 1 Ready
kubectl -n olm wait --for=condition=Ready pod \
  -l olm.catalogSource=operatorhubio-catalog --timeout=300s || true
echo "==> OLM pronto"

#!/usr/bin/env bash
# shellcheck disable=SC1091
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [[ -f "${ROOT_DIR}/.env" ]]; then
  set -a
  # shellcheck disable=SC1090
  source "${ROOT_DIR}/.env"
  set +a
fi

export ROOT_DIR
export CLUSTER_NAME="${CLUSTER_NAME:-aap}"
export NAMESPACE="${NAMESPACE:-aap}"
export PODMAN_CPUS="${PODMAN_CPUS:-6}"
export PODMAN_MEMORY="${PODMAN_MEMORY:-16384}"
export PODMAN_DISK="${PODMAN_DISK:-100}"
export AAP_HOST_PORT="${AAP_HOST_PORT:-30080}"
export AAP_BUNDLE_IMAGE="${AAP_BUNDLE_IMAGE:-registry.redhat.io/ansible-automation-platform/platform-operator-bundle}"
export AAP_BUNDLE_TAG="${AAP_BUNDLE_TAG:-2.6}"
export OLM_VERSION="${OLM_VERSION:-v0.31.0}"
export OPERATOR_SDK_VERSION="${OPERATOR_SDK_VERSION:-v1.39.2}"
export KIND_EXPERIMENTAL_PROVIDER="${KIND_EXPERIMENTAL_PROVIDER:-podman}"
export BIN_DIR="${BIN_DIR:-${ROOT_DIR}/.bin}"
export PATH="${BIN_DIR}:${PATH}"

mkdir -p "${BIN_DIR}"

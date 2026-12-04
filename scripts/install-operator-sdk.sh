#!/usr/bin/env bash
set -euo pipefail
# shellcheck disable=SC1091
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/load-env.sh"

OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
ARCH="$(uname -m)"
case "${ARCH}" in
  x86_64) ARCH="amd64" ;;
  aarch64|arm64) ARCH="arm64" ;;
esac

DEST="${BIN_DIR}/operator-sdk"
if [[ -x "${DEST}" ]] && "${DEST}" version 2>/dev/null | grep -q "${OPERATOR_SDK_VERSION}"; then
  echo "==> operator-sdk ${OPERATOR_SDK_VERSION} già presente"
  exit 0
fi

URL="https://github.com/operator-framework/operator-sdk/releases/download/${OPERATOR_SDK_VERSION}/operator-sdk_${OS}_${ARCH}"
echo "==> Download operator-sdk ${OPERATOR_SDK_VERSION}"
curl -fsSL -o "${DEST}" "${URL}"
chmod +x "${DEST}"
"${DEST}" version

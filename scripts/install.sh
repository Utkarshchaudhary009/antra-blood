#!/bin/sh
set -eu

REPO="Utkarshchaudhary009/antra-blood"
VERSION="${ANTRA_BLOOD_VERSION:-latest}"
INSTALL_DIR="${ANTRA_BLOOD_INSTALL_DIR:-$HOME/.local/bin}"

OS="$(uname -s)"
ARCH="$(uname -m)"

case "$OS" in
  Linux) os_name="linux" ;;
  *)
    echo "error: unsupported OS '$OS' (prebuilt binaries currently support linux-x86_64 only; build from source with Blood)" >&2
    exit 1
    ;;
esac

case "$ARCH" in
  x86_64|amd64) arch_name="x86_64" ;;
  *)
    echo "error: unsupported architecture '$ARCH' (prebuilt binaries currently support linux-x86_64 only; build from source with Blood)" >&2
    exit 1
    ;;
esac

TARGET="${os_name}-${arch_name}"

if [ "$INSTALL_DIR" != "/" ]; then
  INSTALL_DIR="${INSTALL_DIR%/}"
fi

if [ "$VERSION" = "latest" ]; then
  latest_url="$(curl -fsSL --proto '=https' --tlsv1.2 -o /dev/null -w '%{url_effective}' "https://github.com/${REPO}/releases/latest")" || {
    echo "error: failed to resolve latest release tag for ${REPO}" >&2
    exit 1
  }
  latest_url="${latest_url%/}"
  case "$latest_url" in
    "https://github.com/${REPO}/releases/tag/"?*)
      TAG="${latest_url#"https://github.com/${REPO}/releases/tag/"}"
      ;;
    *)
      echo "error: unexpected latest release URL '${latest_url}'" >&2
      exit 1
      ;;
  esac
else
  TAG="$VERSION"
fi

case "$TAG" in
  ""|*[!0-9A-Za-z._-]*|-*|.*|*..*)
    echo "error: invalid release version tag '${TAG}' (expected e.g. v0.1.1)" >&2
    exit 1
    ;;
esac

ARCHIVE="antra-${TAG}-${TARGET}.tar.gz"
BASE_URL="https://github.com/${REPO}/releases/download/${TAG}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

echo "Downloading ${ARCHIVE} (${TAG})..."
curl -fsSL --proto '=https' --tlsv1.2 "${BASE_URL}/SHA256SUMS.txt" -o "${TMP_DIR}/SHA256SUMS.txt"
curl -fsSL --proto '=https' --tlsv1.2 "${BASE_URL}/${ARCHIVE}" -o "${TMP_DIR}/${ARCHIVE}"

checksum_line="$(awk -v f="$ARCHIVE" 'NF == 2 && length($1) == 64 && $1 ~ /^[0-9a-fA-F]+$/ && $2 == f { print $1 "  " $2; n++ } END { if (n != 1) exit 1 }' "${TMP_DIR}/SHA256SUMS.txt")" || {
  echo "error: missing or ambiguous SHA-256 entry for ${ARCHIVE} in SHA256SUMS.txt" >&2
  exit 1
}
if command -v sha256sum >/dev/null 2>&1; then
  (cd "$TMP_DIR" && printf '%s\n' "$checksum_line" | sha256sum -c -)
elif command -v shasum >/dev/null 2>&1; then
  (cd "$TMP_DIR" && printf '%s\n' "$checksum_line" | shasum -a 256 -c -)
else
  echo "error: need sha256sum or shasum to verify download checksum" >&2
  exit 1
fi

tar -C "$TMP_DIR" -xzf "${TMP_DIR}/${ARCHIVE}" antra
mkdir -p "$INSTALL_DIR"
install -m 0755 "${TMP_DIR}/antra" "${INSTALL_DIR}/antra"

installed_version="$("${INSTALL_DIR}/antra" --version)"
echo "Installed ${INSTALL_DIR}/antra (${installed_version})"
case ":${PATH}:" in
  *":${INSTALL_DIR}:"*) ;;
  *)
    echo "note: add '${INSTALL_DIR}' to your PATH to run 'antra' directly." >&2
    ;;
esac

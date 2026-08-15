#!/bin/bash
# Install the BC-250-patched btop as the default `btop` without replacing
# the distro package. Puts a binary at /usr/local/bin/btop (earlier on PATH).
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO="${BC250_BTOP_REPO:-IM0001GT/bc250-btop}"
SRC_REPO="${BC250_BTOP_SRC:-https://github.com/IM0001GT/btop.git}"
SRC_BRANCH="${BC250_BTOP_BRANCH:-amd-fdinfo-busy-fallback}"
FROM_SOURCE=0
FORCE=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [--from-source] [--force] [-h]

Install the Cyan Skillfish / BC-250 btop build as the OS default `btop`.

  --from-source  Clone and compile instead of downloading a release binary
  --force        Install even if this machine does not look like a BC-250
  -h, --help     Show this help

The distro package (e.g. pacman btop) is left in /usr/bin/btop.
This only adds /usr/local/bin/btop. Revert with ./revert.sh
EOF
}

while (( $# > 0 )); do
  case "$1" in
    --from-source) FROM_SOURCE=1; shift ;;
    --force) FORCE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 1 ;;
  esac
done

looks_like_bc250() {
  local id
  id=$(cat /sys/class/drm/card*/device/device 2>/dev/null | tr 'A-F' 'a-f' || true)
  [[ $id == *0x13fe* ]] || lspci -nn 2>/dev/null | grep -qi '1002:13fe'
}

if (( ! FORCE )) && ! looks_like_bc250; then
  echo "This does not look like a BC-250 (PCI 1002:13fe)." >&2
  echo "Pass --force if you still want the patched btop." >&2
  exit 1
fi

need_cmd() { command -v "$1" >/dev/null 2>&1 || { echo "error: need $1" >&2; exit 1; }; }

fetch_release() {
  local dest=$1
  local url="https://github.com/${REPO}/releases/latest/download/btop-bc250-x86_64"
  local sum_url="https://github.com/${REPO}/releases/latest/download/btop-bc250-x86_64.sha256"
  echo "Downloading $url ..."
  if command -v curl >/dev/null; then
    curl -fsSL "$url" -o "$dest"
    curl -fsSL "$sum_url" -o "${dest}.sha256" || true
  else
    need_cmd wget
    wget -qO "$dest" "$url"
    wget -qO "${dest}.sha256" "$sum_url" || true
  fi
  chmod +x "$dest"
  if [[ -s ${dest}.sha256 ]]; then
    (cd "$(dirname "$dest")" && sha256sum -c "$(basename "$dest").sha256")
  fi
}

build_from_source() {
  local dest=$1
  need_cmd git
  need_cmd make
  need_cmd g++
  local work
  work=$(mktemp -d)
  trap 'rm -rf "$work"' RETURN
  echo "Cloning $SRC_REPO ($SRC_BRANCH) ..."
  git clone --depth 1 --branch "$SRC_BRANCH" "$SRC_REPO" "$work/btop"
  echo "Building with GPU_SUPPORT=true ..."
  make -C "$work/btop" -j"$(nproc)" GPU_SUPPORT=true
  install -m 0755 "$work/btop/bin/btop" "$dest"
}

install_as_root() {
  local src=$1
  install -d /usr/local/bin
  install -m 0755 "$src" /usr/local/bin/btop
}

TMP=$(mktemp)
trap 'rm -f "$TMP" "${TMP}.sha256"' EXIT

if [[ -x $SCRIPT_DIR/btop-bc250-x86_64 ]]; then
  echo "Using binary next to install.sh"
  install -m 0755 "$SCRIPT_DIR/btop-bc250-x86_64" "$TMP"
elif (( FROM_SOURCE )); then
  build_from_source "$TMP"
else
  fetch_release "$TMP"
fi

"$TMP" --version | head -3 || { echo "error: binary failed to run" >&2; exit 1; }

if [[ $(id -u) -eq 0 ]]; then
  install_as_root "$TMP"
else
  echo "Installing to /usr/local/bin/btop (sudo) ..."
  sudo install -d /usr/local/bin
  sudo install -m 0755 "$TMP" /usr/local/bin/btop
fi

hash -r 2>/dev/null || true
echo
echo "Installed. Default btop is now:"
echo "  $(command -v btop)"
/usr/local/bin/btop --version | head -3
echo
echo "Official package left at /usr/bin/btop"
echo "Revert with:  $( [[ -f $SCRIPT_DIR/revert.sh ]] && echo "$SCRIPT_DIR/revert.sh" || echo "./revert.sh" )"

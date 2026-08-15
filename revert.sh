#!/bin/bash
# Remove the /usr/local/bin/btop override so the distro package is used again.
set -euo pipefail

if [[ $(id -u) -ne 0 ]]; then
  exec sudo -- "$0" "$@"
fi

if [[ -e /usr/local/bin/btop ]]; then
  rm -f /usr/local/bin/btop
  echo "Removed /usr/local/bin/btop"
else
  echo "/usr/local/bin/btop was not present"
fi

if [[ -x /usr/bin/btop ]]; then
  echo "Official btop: /usr/bin/btop  ($(/usr/bin/btop --version | head -1))"
else
  echo "No /usr/bin/btop — install the distro package if you still want btop."
fi

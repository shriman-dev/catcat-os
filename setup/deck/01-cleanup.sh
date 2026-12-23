#!/usr/bin/env bash
source "${BUILD_SCRIPT_LIB}"
set -xeuo pipefail
shopt -s dotglob

# Allow auto power saving on deck image
rm -vf /usr/lib/NetworkManager/conf.d/better-wifi-perf.conf

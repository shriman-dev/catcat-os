#!/usr/bin/env bash
source "${PROJECT_SHLIB}"
set -xeuo pipefail
shopt -s dotglob

# Allow auto power saving on deck image
rm -vf /usr/lib/NetworkManager/conf.d/better-wifi-perf.conf

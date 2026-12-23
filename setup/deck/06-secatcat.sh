#!/usr/bin/env bash
source "${BUILD_SCRIPT_LIB}"
set -xeuo pipefail

###########
# Network #
###########
bash -xeu /usr/bin/localdnsctl -v --switch-backend dnsmasq
LOCALDNS_CACHE="${BUILD_CACHE_DIR}/fetched/localdns" \
bash -xeu /usr/bin/localdnsctl -v --setup store

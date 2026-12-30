#!/usr/bin/env bash
source "${PROJECT_SHLIB}"
set -xeuo pipefail

###########
# Network #
###########
bash -xeu /usr/bin/localdnsctl -v --switch-backend dnsmasq
LOCALDNS_CACHE="${PROJECT_CACHE}/fetched/localdns" \
bash -xeu /usr/bin/localdnsctl -v --setup store

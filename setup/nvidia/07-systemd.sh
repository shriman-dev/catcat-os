#!/usr/bin/env bash
source "${PROJECT_SHLIB}"
set -xeuo pipefail

log "INFO" "Enabling system services"
systemctl -f enable nvctk-cdi.service
#systemctl -f enable nvidia-powerd.service

DISABLE_SERVICES=(
    "akmods-keygen@akmods-keygen.service"
    "akmods-keygen.target"
    "nvidia-persistenced.service"
)

log "INFO" "Disabling and masking system services"
systemctl disable "${DISABLE_SERVICES[@]}" || true
systemctl mask "${DISABLE_SERVICES[@]}" || true
log "INFO" "Disabled system services"

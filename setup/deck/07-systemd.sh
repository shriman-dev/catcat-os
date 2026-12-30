#!/usr/bin/env bash
source "${PROJECT_SHLIB}"
set -xeuo pipefail

#log "INFO" "Enabling system services"

#log "INFO" "Enabled system services"

DISABLE_SERVICES=(
    "ds-inhibit.service"
    "tuned-ppd.service"
    "tuned.service"
    "inputplumber.service"
)

log "INFO" "Disabling and masking system services"
systemctl disable "${DISABLE_SERVICES[@]}" || true
systemctl mask "${DISABLE_SERVICES[@]}" || true
log "INFO" "Disabled system services"

log "INFO" "Disabling and masking system services"
systemctl disable ds-inhibit.service || true
systemctl mask ds-inhibit.service || true
log "INFO" "Disabled system services"

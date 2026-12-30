#!/usr/bin/env bash
source "${PROJECT_SHLIB}"
set -xeuo pipefail

REMOVE_PKGS=(
#    "rocm"
    "rocm-hip"
    "rocm-core"
    "rocm-opencl"
    "amdsmi"
    "rocm-smi"
    "rocminfo"
    "rocm-clinfo"
    "amdgpu_top"
)

log "INFO" "Debloating..."
dnf5 -y remove "${REMOVE_PKGS[@]}"
dnf5 -y autoremove
log "INFO" "Debloat Done"

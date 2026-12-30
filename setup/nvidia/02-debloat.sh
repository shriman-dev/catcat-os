#!/usr/bin/env bash
source "${PROJECT_SHLIB}"
set -xeuo pipefail

log "INFO" "Debloating..."
dnf5 -y remove \
        amdgpu_top \
        rocm \
        rocm-core \
        rocm-hip \
        rocm-opencl \
        rocm-clinfo \
        rocm-smi \
        amdsmi
dnf5 -y autoremove
log "INFO" "Debloat Done"

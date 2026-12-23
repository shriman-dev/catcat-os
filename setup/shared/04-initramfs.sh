#!/usr/bin/env bash
source "${BUILD_SCRIPT_LIB}"
set -xeuo pipefail

log "INFO" "Regenerating initramfs"
readarray -t KERNEL_PATH < \
    <(find /usr/lib/modules -mindepth 2 -maxdepth 2 -type f -name "vmlinuz" -exec dirname -- {} \;)

DRACUT="/usr/bin/dracut"
# Use dracut cliwrap if already installed
[[ -f "/usr/libexec/rpm-ostree/wrapped/dracut" ]] &&
    DRACUT="/usr/libexec/rpm-ostree/wrapped/dracut"

# Set dracut log levels via temporary config file
# To prevent performance issues from default journal logging
temp_conf_file="$(mktemp '/etc/dracut.conf.d/zzz-loglevels-XXXXXXXXXXXXXXX.conf')"
cat > "${temp_conf_file}" <<'EOF'
stdloglvl=4
sysloglvl=0
kmsgloglvl=0
fileloglvl=0
EOF

if [[ "${#KERNEL_PATH[@]}" -gt 1 ]]; then
    log "WARN" "Multiple kernel versions found"
    log "WARN" "Single kernel recommended for faster initramfs regeneration"
elif [[ "${#KERNEL_PATH[@]}" -eq 0 ]]; then
    die "Failed to find kernel"
fi

# Fix for dracut xattr copy fail when TMPDIR is tmpfs
export TMPDIR="/var/cache/dracut-build"
mkdir -vp "${TMPDIR}"
for kernel_path in "${KERNEL_PATH[@]}"; do
    kernel_ver="$(basename -- "${kernel_path}")"
    initramfs_image="${kernel_path}/initramfs.img"
    log "INFO" "Starting initramfs regeneration for kernel version: ${kernel_ver}"
    ${DRACUT} --reproducible --no-hostonly \
              --zstd --force \
              --add "ostree" \
              --kver "${kernel_ver}" \
              "${initramfs_image}"
    chmod -v 0600 "${initramfs_image}"
done

rm -vf -- "${temp_conf_file}"

log "INFO" "Initramfs regeneration completed"

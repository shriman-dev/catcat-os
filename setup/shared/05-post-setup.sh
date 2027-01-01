#!/usr/bin/env bash
source "${PROJECT_SHLIB}"
set -xeuo pipefail

# Kernel sign checks
log "INFO" "Verifying kernel checksum generated during secureboot signing"
ker_checksum_dir="/usr/share/${PROJECT_NAME}/kernel_checksum"
for kver_sha in "${ker_checksum_dir}"/*.sha; do
    sha256sum --strict -c "${kver_sha}" ||
        die "Kernel was modified, checksum mismatch for kernel version: ${kver_sha}"
done
log "INFO" "Kernel checksum verified"

log "INFO" "Running post setup cleanup"
# Remove packages no longer needed
log "INFO" "Running package removal"
REMOVE_PKGS=(
    "akmod-nvidia"
    "akmods"
    #"make"
    #"gcc"
    #"gcc-c++"
    #"kernel-headers"
    #"${PROJECT_KERNEL:-"kernel"}-devel"
    #"${PROJECT_KERNEL:-"kernel"}-devel-matched"
)

dnf5 -y remove "${REMOVE_PKGS[@]}"
dnf5 -y autoremove
#dnf5 clean all
log "INFO" "Packages removed"


# Remove junk
# Disable gnome software running in background
if rpm -q gnome-software; then
    log "INFO" "Disabling gnome software from running in background"
    rm -vf /etc/xdg/autostart/org.gnome.Software.desktop \
           /usr/etc/xdg/autostart/org.gnome.Software.desktop \
           /usr/lib/systemd/user/gnome-software.service \
           /usr/share/dbus-1/services/org.gnome.Software.service \
           /usr/share/dbus-1/services/org.freedesktop.PackageKit.service
fi

# Remove stuffs in skel
#/etc/skel/.config/autostart
#/etc/skel/.config/user-tmpfiles.d \
rm -rvf /etc/skel/.git \
        /etc/skel/.mozilla

# Remove .rpmnew files in /etc/dnscrypt-proxy
rm -vf /etc/dnscrypt-proxy/*.rpmnew

# Remove symlink resolv conf and create empty one
if [[ -L "/etc/resolv.conf" ]]; then
    rm -v "/etc/resolv.conf"
    touch "/etc/resolv.conf"
fi

# Move user/group entries from /etc to /usr/lib so they persist across chroots and container mounts
relocate_accounts() {
    local src="${1}" dst="${2}" shadow="${3}" keep="${4}" reset="${5}"
    local out line name

    [[ -f "${src}" ]] || return 0
    out=$(grep -vE -- "${keep}" "${src}") || true
    [[ -n "${out}" ]] || return 0

    log "INFO" "Moving the following entries from ${src} to ${dst}"
    echo "${out}"

    { cat "${dst}" 2>/dev/null || true; echo "${out}"; } > "${dst}.new"
    mv -f -- "${dst}.new" "${dst}"

    # Fail the build rather than ship an image where user/group entries went missing
    while IFS= read -r line; do
        if ! grep -qxF -- "${line}" "${dst}"; then
            err "'${line}' did not persist in ${dst}"
            return 1
        fi
    done <<< "${out}"

    printf '%s\n' "${reset}" > "${src}"

    if [[ -f "${shadow}" ]]; then
        while IFS= read -r line; do
            name="${line%%:*}"
            sed -i "/^${name}:/d" "${shadow}"
        done <<< "${out}"
    fi
}

relocate_accounts "/etc/passwd" "/usr/lib/passwd" "/etc/shadow" \
                  '^root:' 'root:x:0:0:root:/root:/bin/bash'
relocate_accounts "/etc/group" "/usr/lib/group" "/etc/gshadow" \
                  '^(root|wheel):' $'root:x:0:\nwheel:x:10:'

# Extra lock files created by container processes that might cause issues
rm -vf /etc/.pwd.lock \
       /etc/passwd- \
       /etc/group- \
       /etc/shadow- \
       /etc/gshadow- \
       /etc/subuid- \
       /etc/subgid-

# Clear old kernel images and boot artifacts from /boot
find /usr/lib/sysimage/libdnf5 \
     /boot /tmp \
     -mindepth 1 -exec rm -rf {} +

find /var/ -mindepth 1 -maxdepth 1 -type d \
    -not -name "cache" \
    -not -name "log" \
    -exec rm -rvf {} +
find /var/cache/ -mindepth 1 -maxdepth 1 -type d \
    -not -name "libdnf*" \
    -not -name "${PROJECT_NAME}" \
    -exec rm -rf {} +

# Relink the rpm-ostree-base-db to the current system rpmdb via hard links
# to prevent carry over package info from the base image
# See: https://github.com/coreos/rpm-ostree/issues/4554
# https://forge.fedoraproject.org/atomic/tracker/issues/82
for file in rpmdb.sqlite rpmdb.sqlite-shm rpmdb.sqlite-wal; do
    target="/usr/share/rpm/${file}"
    link_path="/usr/lib/sysimage/rpm-ostree-base-db/${file}"
    if [[ -f "${target}" && -f "${link_path}" ]]; then
        # Note, this needs to be a hardlink, not a symbolic link.
        ln -f "${target}" "${link_path}"
    fi
done

# Resets timestamps in /usr, /etc, and /opt to the Unix epoch
# to prevent unnecessary file duplication in overlayfs layers and minimize image size
# See: https://github.com/coreos/chunkah/issues/160
if has_cmd fd; then
    fd -HI --changed-within '1970-01-01T00:00:00Z' . /etc /opt /usr \
           -X touch -h -a -m -d '1970-01-01T00:00:00Z'
    touch -h -a -m -d '1970-01-01T00:00:00Z' /etc /opt /usr
else
    find /etc /opt /usr -newermt '1970-01-01T00:00:00Z' \
                        -exec touch -h -a -m -d '1970-01-01T00:00:00Z' {} +
fi

log "INFO" "Post setup configuration"
mkdir -vp "/var/tmp"
chmod -vR 1777 "/var/tmp"

#gdu /usr --non-interactive

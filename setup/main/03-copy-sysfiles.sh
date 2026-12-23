#!/usr/bin/env bash
source "${BUILD_SCRIPT_LIB}"
set -xeuo pipefail

BUILD_FILES_DIR="${BUILD_ROOT_DIR}/files"
SYS_CACHE="${BUILD_CACHE_DIR}/system-remote-configs"
FETCHED="${BUILD_CACHE_DIR}/fetched"

log "INFO" "Copying default configurations and files"
# CachyOS settings
cachy="${BUILD_CACHE_DIR}/conf_repos/cachyos_settings"
mv -v "${cachy}/usr/lib/modprobe.d"/*amdgpu.conf \
      "${cachy}/usr/lib/modprobe.d/cachy-amdgpu.conf" || true
mv -v "${cachy}/usr/lib/modprobe.d"/*blacklist.conf \
      "${cachy}/usr/lib/modprobe.d/cachy-blacklist.conf" || true
ocopy --tar-opts \
      --exclude='.git' \
      --exclude='usr/bin/dlss-swapper*' \
      --exclude='usr/lib/modprobe.d/nvidia.conf' \
      --exclude='usr/lib/udev/rules.d/71-nvidia.rules' \
      "${cachy}" /
unset cachy

# Default settings
ocopy    "${BUILD_FILES_DIR}/system" /
ocopy -v "${BUILD_FILES_DIR}/dconf" /etc/dconf/db/distro.d

log "INFO" "Fetching remote configurations"
# Justfiles
#

# Flathub repo
ensure_dir "${SYS_CACHE}/etc/flatpak/remotes.d"
ocurl "${SYS_CACHE}/etc/flatpak/remotes.d/flathub.flatpakrepo" \
      "https://dl.flathub.org/repo/flathub.flatpakrepo"


# Udev rules
get_ghraw --dstd "${SYS_CACHE}/usr/lib/udev/rules.d" --repo "M0Rf30/android-udev-rules" \
          -f "51-android.rules"

if [[ ! -d "${FETCHED}/gamedev_udev" ]]; then
    oget "/tmp/game-devices-udev.zip" \
        "https://codeberg.org/fabiscafe/game-devices-udev/archive/main.zip" &&
    unarchive "/tmp/game-devices-udev.zip" "${FETCHED}/gamedev_udev"
fi

ocopy -v "${BUILD_CACHE_DIR}/conf_repos/ublue_packages/packages/ublue-os-udev-rules/src/udev-rules.d" \
         "/usr/lib/udev/rules.d"
ocopy -v "${FETCHED}/gamedev_udev/game-devices-udev/src" \
         "/usr/lib/udev/rules.d"

# Modules blacklist from secureblue
get_ghraw --dstd "${SYS_CACHE}/usr/lib/modprobe.d" --repo "secureblue/secureblue" \
          --repod "files/system/usr/lib/modprobe.d" \
          --flist "secureblue.conf" "secureblue-framebuffer.conf"
sed -i -e "s|^install bluetooth|#install bluetooth|" \
       -e "s|^install btusb|#install btusb|" "${SYS_CACHE}/usr/lib/modprobe.d/secureblue.conf"

# Chrony Configuration
get_ghraw --dstd "${SYS_CACHE}/etc" --repo "secureblue/secureblue" \
          --repod "files/system/etc" -f "chrony.conf"

# Copy cached files
ocopy "${SYS_CACHE}" /
log "INFO" "Copying done"

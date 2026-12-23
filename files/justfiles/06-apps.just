# Install default and extra flatpak apps
[group("apps")]
install-catcat-flatpaks:
    #!/usr/bin/bash
    sudo /usr/libexec/catcat-flatpak-manager --system --install-all

# App for controlling fans on msi laptops
[group("apps")]
install-mcontrolcenter:
    #!/usr/bin/bash
    source /usr/lib/catcat-os/bash-lib.sh
    log "INFO" "Installing mcontrolcenter"
    sudo -v # Ask for sudo password upfront
    TMP_DIR="$(mktemp -d)"
    pkg_name="mcontrolcenter"
    latest_pkg_url="$(get_ghpkg_url 'MControlSuite/MControlCenter' 'bin\.tar\.gz$')"
    pkg_archive="${TMP_DIR}/$(basename -- ${latest_pkg_url})"

    umask 0022
    mkdir -vp "${pkg_archive}.extract"
    oget "${pkg_archive}" "${latest_pkg_url}"
    unarchive "${pkg_archive}" "${pkg_archive}.extract"

    auto_fold_dir=($(sub_populated_dirs "${pkg_archive}.extract"))

    sed -i "s|/usr/|/usr/local/|" "${auto_fold_dir[0]}"/app/mcontrolcenter.helper.service
    sed -i "s|/usr/|/usr/local/|" "${auto_fold_dir[0]}"/app/mcontrolcenter.desktop
    sed -i "s|/usr/|/usr/local/|" "${auto_fold_dir[0]}"/install.sh
    cd -- "${auto_fold_dir[0]}"
    sudo "${auto_fold_dir[0]}"/install.sh
    ln -svf /usr/local/share/applications/mcontrolcenter.desktop \
                ${SUDO_USER}/.config/autostart/mcontrolcenter.desktop
    cd -
    rm -rf "${TMP_DIR}"
    log "INFO" "All Done."

# Install llama.cpp vulkan. Rerunning this will reinstall/update llama.cpp
[group("apps")]
llama-cpp-vk:
    #!/usr/bin/bash
    set -euo pipefail
    source /usr/lib/catcat-os/bash-lib.sh

    TMP_DIR="$(mktemp -d)"
    LIBEXEC_DIR="${HOME}/.local/lib"
    GHPKG_PRERELEASE=1

    if [[ ${EUID} -eq 0 ]]; then
        umask 0022
        LIBEXEC_DIR="/usr/local/libexec"
    fi

    err_cleanup() {
        err "Installation failed: llama-cpp-vk"
        bakrestore "${LIBEXEC_DIR}/llama-cpp-vk" &&
            log "NOTE" "Restored to previous version"
        rm -rf "${TMP_DIR}"; exit 1
    }

    log "INFO" "Installing and setting up: llama-cpp-vk"
    trap err_cleanup INT TERM ERR
    bakstore "${LIBEXEC_DIR}/llama-cpp-vk"
    (
        get_ghpkg --name "llama-cpp-vk" --repo "ggml-org/llama.cpp" \
                  --regx 'ubuntu-vulkan-x64\.tar\.gz$' \
                  --libexec --force
    ) || err_cleanup

    rm -rf "${LIBEXEC_DIR}/llama-cpp-vk.bak"
    rm -rf "${TMP_DIR}"
    log "INFO" "Operation done for: llama-cpp-vk"

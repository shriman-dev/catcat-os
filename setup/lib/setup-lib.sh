#!/usr/bin/env bash
source "${BUILD_SETUP_DIR}/lib/bash-lib.sh"

setup_heading() {
    local heading="${1}"
    symmetric_heading "${heading}" "=" "" "bold"
}

run_step() {
    local color="${1}" heading="${2}" run_script=("${3}"); shift 3
    local args=("$@")

    enclosed_heading "${STAGE:-}${heading}" "=" "" "${color}"

    [[ ${#args[@]} -eq 0 ]] || run_script+=("$@")

    { toggle_trace; } 2>/dev/null
    "${run_script[@]}"
    { toggle_trace; } 2>/dev/null
}

enable_rpm_repos() {
    # Preparation
    sed -i -E 's|^ID=.*|ID="fedora"|' /usr/lib/os-release
    rpm -q dnf5-plugins || dnf5 -y install dnf5-plugins

    local copr
    for copr in "${copr_list[@]}"; do
        dnf5 -y copr enable "${copr}"
    done

    # Always remove cisco repo
    if [[ -f "/etc/yum.repos.d/fedora-cisco-openh264.repo" ]]; then
        rm -vf "/etc/yum.repos.d/fedora-cisco-openh264.repo"
    fi

    # Terra Repo
    if [[ ! -f "/etc/yum.repos.d/terra.repo" ]]; then
        dnf5 -y install \
                --setopt=terra.skip_if_unavailable=False \
                --nogpgcheck --repofrompath \
                'terra,https://repos.fyralabs.com/terra$releasever' \
                terra-release{,-extras,-mesa} terra-gpg-keys
#        dnf5 -y install --nogpgcheck --repofrompath \
#                'terra-multimedia,https://repos.fyralabs.com/terra$releasever' \
#                terra-release-multimedia
        dnf5 -y config-manager setopt "terra*.enabled=0"
        dnf5 -y config-manager setopt \
                "*terra*.exclude=nerd-fonts topgrade scx-* python3-protobuf zlib-devel"
    fi

    # Negativo17 Multimedia Repo
    if [[ ! -f "/etc/yum.repos.d/fedora-multimedia.repo" ]]; then
        dnf5 -y config-manager addrepo \
             --from-repofile="https://negativo17.org/repos/fedora-multimedia.repo"
        dnf5 -y config-manager setopt fedora-multimedia.enabled=0
        dnf5 -y config-manager setopt fedora-multimedia.priority=90
    fi

    # Rpmfusion Repo
#    dnf5 -y install \
#    https://download1.rpmfusion.org/free/fedora/rpmfusion-free-release-$(rpm -E %fedora).noarch.rpm \
#    https://download1.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-$(rpm -E %fedora).noarch.rpm

    # NVIDIA Repos
    if [[ ! -f "/etc/yum.repos.d/fedora-nvidia.repo" ]]; then
        dnf5 -y config-manager addrepo \
             --from-repofile="https://negativo17.org/repos/fedora-nvidia.repo"
        dnf5 -y config-manager addrepo \
             --from-repofile="https://nvidia.github.io/libnvidia-container/stable/rpm/nvidia-container-toolkit.repo"
        dnf5 -y config-manager setopt fedora-nvidia.enabled=0
        dnf5 -y config-manager setopt nvidia-container-toolkit.enabled=0
        dnf5 -y config-manager setopt nvidia-container-toolkit.gpgcheck=1
    fi

    log "INFO" "Setting metalinks in RPM repos to use HTTPS protocol"
    for dnf_repo in /etc/yum.repos.d/*.repo; do
        grep -E -- '^metalink=.*metalink\?protocol=https&' "${dnf_repo}" ||
            sed -i 's/metalink?/metalink?protocol=https\&/g' "${dnf_repo}"
    done
}

disable_rpm_repos() {
    rm -vf /etc/yum.repos.d/_copr_ublue-os-akmods.repo

    local copr
    for copr in "${copr_list[@]}"; do
        dnf5 -y copr disable "${copr}"
    done
}

# SC2153 - Possible Misspelling: MYVARIABLE may not be assigned
# shellcheck disable=SC2153
rpm_repos() {
    local action="${1}"
    local copr_list=(
        "bieszczaders/kernel-cachyos-addons"
#        "ublue-os/bazzite"
#        "ublue-os/bazzite-multilib"
#        "ublue-os/staging"
#        "ublue-os/packages"
#        "kylegospo/unl0kr"
#        "atim/starship"
#        "zeno/scrcpy"
#        "atim/lazygit"
    )
    [[ -n "${COPR_LIST[*]}" ]] && copr_list+=("${COPR_LIST[@]}")

    case "${action}" in
        enable)
            log "INFO" "Adding extra RPM repos"
            { toggle_trace; } 2>/dev/null
            enable_rpm_repos
            { toggle_trace; } 2>/dev/null
            log "INFO" "Added extra repos"
            ;;
        disable)
            log "INFO" "Disabling repos no longer needed"
            { toggle_trace; } 2>/dev/null
            disable_rpm_repos
            { toggle_trace; } 2>/dev/null
            log "INFO" "Disabled unneeded repos"
            ;;
        *) die "Unknown argument: ${action}"
            ;;
    esac
}

dnf_action() {
    local operation="${1}" dnf_cmd; shift

    dnf_cmd=("dnf5" "-y")

    [[ $# -eq 0 ]] && die "No argument provided"
    while [[ $# -gt 0 ]]; do
        case ${1} in
            repo)
                dnf_cmd+=(
                    "--enable-repo=${2}"
                    "${operation}"
                )
                shift 2
                ;;
            from-repo)
                dnf_cmd+=(
                    "--enable-repo=${2}"
                    "${operation}"
                    "--from-repo=${2}"
                )
                shift 2
                ;;
            weak-deps)
                dnf_cmd+=(
                    "--setopt=install_weak_deps=True"
                )
                shift
                ;;
            *)
                break
                ;;
        esac
    done

    [[ ! " ${dnf_cmd[*]} " =~ " ${operation} " ]] && dnf_cmd+=("${operation}")

    { toggle_trace; } 2>/dev/null
    "${dnf_cmd[@]}" "$@"
    { toggle_trace; } 2>/dev/null
}

# Download remote RPMs to cache
rpm_dl() {
    local rpm_archive="${BUILD_CACHE_DIR}/rpm/${1}.rpm" rpm_url
    { toggle_trace; } 2>/dev/null
    ensure_dir "$(dirname -- "${rpm_archive}")" >&2
    if [[ ! -f "${rpm_archive}" ]]; then
        rpm_url="$(get_ghpkg_url "${2}" "${3}" "${4:-}")"
        oget "${rpm_archive}" "${rpm_url}" >&2
        echo "${rpm_archive}"
    else
        echo "${rpm_archive}"
    fi
    { toggle_trace; } 2>/dev/null
}

# shellcheck disable=SC2153
pkgs_install() {
    local pkgs_type="${1}" pkg dnf_pkgs=() external_pkgs=() rpm_repos _rpm_repos; shift
    rpm_repos=(
        "terra"
        "terra-extras"
        "${RPM_REPOS[@]}"
    )
    [[ -n "${RPM_REPOS[*]}" ]] && rpm_repos+=("${RPM_REPOS[@]}")
    _rpm_repos="$(tr ' ' ',' <<< "${rpm_repos[@]}")"

    for pkg in "$@"; do
        { [[ "${pkg}" == ++* ]] && external_pkgs+=("${pkg#++}"); } || dnf_pkgs+=("${pkg}")
    done

    if [[ ${#dnf_pkgs[@]} -ne 0 ]]; then
        log "INFO" "Installing ${pkgs_type^} RPM Package(s)"
        dnf_action install repo "${_rpm_repos}" "${dnf_pkgs[@]}"
    fi
    if [[ ${#external_pkgs[@]} -ne 0 ]]; then
        log "INFO" "Installing ${pkgs_type^} External Package(s)"
        { toggle_trace; } 2>/dev/null
        "${BUILD_SETUP_DIR}/shared/pkgs-external.sh" "${external_pkgs[@]}"
        { toggle_trace; } 2>/dev/null
    fi
    log "INFO" "${pkgs_type^} package(s) installed successfully"
}

# Customize chunkah layers
# See: https://github.com/coreos/chunkah#customizing-the-layers
assign_chunk() {
    local component="$1" interval="$2" path
    shift 2
    for path in "$@"; do
        if [[ -e "${path}" && ! -L "${path}" ]]; then
            setfattr -n user.component -v "${component}" "${path}"
            setfattr -n user.update-interval -v "${interval}" "${path}"
        fi
    done
}

kernel_add() {
    { toggle_trace; } 2>/dev/null
    "${BUILD_SETUP_DIR}/shared/pkgs-kernel.sh"
    { toggle_trace; } 2>/dev/null
}

pkgs_hwaccel() {
    { toggle_trace; } 2>/dev/null
    "${BUILD_SETUP_DIR}/shared/pkgs-hwaccel.sh"
    { toggle_trace; } 2>/dev/null
}

alias setup-waydroid := configure-waydroid

# Launch Waydroid configuration helper. Options: init | configure | gpu | integration | reset | helper
[group("apps")]
configure-waydroid ACTION="":
    #!/usr/bin/bash
    source /usr/lib/catcat-os/bash-lib.sh
    OPTION="{{ ACTION }}"
    VARIANT_IMAGE="$(grep -- 'VARIANT_ID' /usr/lib/os-release)"
    # Get current Waydroid status
    WAYDROID_STATUS_RUNNING="$(systemctl is-active waydroid-container || echo "unknown")"
    WAYDROID_STATUS="${yellow}Disabled And ${WAYDROID_STATUS_RUNNING^}${normal}"
    if systemctl is-enabled --quiet waydroid-container; then
        WAYDROID_STATUS="${green}Enabled And ${WAYDROID_STATUS_RUNNING^}${normal}"
    fi
    if [ "${OPTION}" == "help" ]; then
      echo "Usage: ujust configure-waydroid <option>"
      echo "  <option>: Specify the quick option to skip the prompt"
      echo "  Use 'init' to select Initialize Waydroid"
      echo "  Use 'config' to select Configure Waydroid"
      echo "  Use 'gpu' to choose Select GPU for Waydroid"
      echo "  Use 'integrate' to enable desktop window integration for Waydroid"
      echo "  Use 'reset' to reset Waydroid (also removes waydroid-related files from user home)"
      echo "  Use 'helper' to install waydroid-helper app (https://github.com/waydroid-helper/waydroid-helper)"
      exit 0
    elif [ "${OPTION}" == "" ]; then
      echo -e "${bold}Waydroid Setup${normal}"
      echo -e "${bold}Waydroid Status:${normal} ${WAYDROID_STATUS}"
        OPTION=$(ugum choose "Initialize Waydroid" \
                             "Configure Waydroid" \
                             "Select GPU for Waydroid" \
                             "Enable Desktop Window Integration" \
                             "Reset Waydroid (also removes waydroid-related files from user home)" \
                             "Install waydroid-helper app")
    fi

    case "${OPTION}" in
        "Initialize Waydroid"|init|initialize)
            log "INFO" "Initializing Waydroid..."
            if [[ ! "${VARIANT_IMAGE}" =~ "catcat-os-hh" ]]; then
                sudo systemctl enable --now waydroid-container
            fi
            log "INFO" "This might take a bit, please be patient"
            sudo waydroid init -c 'https://ota.waydro.id/system' -v 'https://ota.waydro.id/vendor'
            sudo restorecon -R /var/lib/waydroid
            log "INFO" "Waydroid has been initialized"
            log "INFO" "Please run waydroid once before you Configure Waydroid"
            echo ""
            ;;
        "Configure Waydroid"|config|configure)
            log "INFO" "Running Waydroid configuration helper..."
            TMP_DIR="$(mktemp -d)"
            export UV_LINK_MODE=copy
            sudo -v # Ask for sudo password upfront
            git clone --depth 1 https://github.com/ublue-os/waydroid_script.git "${TMP_DIR}"
            cd -- "${TMP_DIR}"
            uv -q venv
            source "${TMP_DIR}/.venv/bin/activate"
            uv pip install -r "${TMP_DIR}/requirements.txt"
            sudo \
                env TMP_DIR="${TMP_DIR}" \
                bash -c '
                    source "${TMP_DIR}/.venv/bin/activate"
                    python "${TMP_DIR}/main.py"
                '
            deactivate
            cd - >/dev/null
            sudo rm -rf "${TMP_DIR}"
            echo ""
            ;;
        "Select GPU for Waydroid"|gpu|graphics-card)
            log "INFO" "Selecting GPU for Waydroid..."
            sudo /usr/bin/waydroid-choose-gpu
            echo ""
            ;;
        "Enable Desktop Window Integration"|integrate|integration)
            log "INFO" "Enabling desktop window integration for Waydroid..."
            waydroid prop set persist.waydroid.multi_windows true
            echo ""
            ;;
        "Reset Waydroid (also removes waydroid-related files from user home)"|reset)
            log "INFO" "Resetting Waydroid..."
            sudo rm -rf /var/lib/waydroid \
                        /home/.waydroid \
                        "${HOME}/waydroid" \
                        "${HOME}/.share/waydroid" \
                        "${HOME}/.local/share/waydroid" \
                        "${HOME}/.local/share/applications"/*aydroid*
            log "INFO" "Waydroid has been ${green}reset${normal}."
            echo ""
            ;;
        "Install waydroid-helper app"|helper)
            TMP_DIR="$(mktemp -d)"
            BIN_DIR="${HOME}/.local/bin"
            err_cleanup() {
                err "Installation failed: waydroid-helper"
                bakrestore "${BIN_DIR}/waydroid-helper.AppImage" &&
                    log "NOTE" "Restored to previous version"
                rm -rf "${TMP_DIR}"; exit 1
            }
            log "INFO" "Installing waydroid-helper..."
            trap err_cleanup INT TERM ERR
            bakstore "${BIN_DIR}/waydroid-helper.AppImage"
            (
                get_ghpkg --name "waydroid-helper.AppImage" \
                          --repo "waydroid-helper/waydroid-helper" \
                          --regx 'x86_64\.AppImage$' \
                          --rawbin --force
            ) || err_cleanup
            ln -sf "${HOME}/.local/bin/waydroid-helper.AppImage" "${HOME}/Me/Desktop"
            rm -rf "${BIN_DIR}/waydroid-helper.AppImage.bak"
            rm -rf "${TMP_DIR}"
            log "INFO" "Install complete, waydroid-helper has been added to apps grid/menu"
            echo ""
            ;;
        *)
            log "INFO" "No changes made."
            echo ""
            ;;
    esac

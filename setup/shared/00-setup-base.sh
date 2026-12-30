#!/usr/bin/env bash
set -euo pipefail
umask 0022
source "${PROJECT_SHLIB}"
STAGE="BASE: "

# Set build status
[[ -d "/etc/${PROJECT_NAME}" ]] && echo "1" > "/run/CURRENT_PROJECT"
[[ -d "${PROJECT_CACHE}" ]] && echo "1" > "/run/REBUILDING_IMAGE"

setup_heading "Build Stage - ${STAGE%:*} | Image - ${IMAGE_NAME}:${IMG_FLAVOR}"

run_step "green" "Preparing System Environment" \
         "${PROJECT_SETUP}/shared/01-prep-env.sh"

# Exit when image is being re/built on base image of current project
[[ -f "/run/CURRENT_PROJECT" ]] && exit 0

run_step "blue" "Cleaning Up" \
         "${PROJECT_SETUP}/main/01-cleanup.sh"

run_step "yellow" "Debloating" \
         "${PROJECT_SETUP}/main/02-debloat.sh"

run_step "cyan" "Copying System Default Files" \
         "${PROJECT_SETUP}/main/03-copy-sysfiles.sh"

run_step "purple" "Installing Desktop Packages" \
         "${PROJECT_SETUP}/main/04-pkgs-install.sh"

run_step "green" "Applying Various Themes" \
         "${PROJECT_SETUP}/main/05-theming.sh"

run_step "blue" "Enhancing Security" \
         "${PROJECT_SETUP}/main/06-secatcat.sh"

run_step "yellow" "Configuring Systemd Services" \
         "${PROJECT_SETUP}/main/07-systemd.sh"

run_step "cyan" "Tweaks And Fixes" \
         "${PROJECT_SETUP}/main/08-tweaks-fixes.sh"

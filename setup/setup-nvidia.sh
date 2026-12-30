#!/usr/bin/env bash
set -euo pipefail
umask 0022
source "${PROJECT_SHLIB}"
STAGE="${IMG_FLAVOR^^}: "

"${PROJECT_SETUP}/shared/00-setup-base.sh"

setup_heading "Build Stage - ${STAGE%:*} | Image - ${IMAGE_NAME}:${IMG_FLAVOR}"

#run_step "blue" "Cleaning Up" \
#         "${PROJECT_SETUP}/nvidia/01-cleanup.sh"

run_step "yellow" "Debloating" \
         "${PROJECT_SETUP}/nvidia/02-debloat.sh"

run_step "cyan" "Installing NVIDIA Packages" \
         "${PROJECT_SETUP}/nvidia/04-pkgs-install.sh"

run_step "purple" "Copying System Default Files" \
         "${PROJECT_SETUP}/nvidia/03-copy-sysfiles.sh"

#run_step "green" "Applying Various Themes" \
#         "${PROJECT_SETUP}/nvidia/05-theming.sh"

#run_step "blue" "Enhancing Security" \
#         "${PROJECT_SETUP}/nvidia/06-secatcat.sh"

run_step "yellow" "Configuring Systemd Services" \
         "${PROJECT_SETUP}/nvidia/07-systemd.sh"

run_step "cyan" "Tweaks And Fixes" \
         "${PROJECT_SETUP}/nvidia/08-tweaks-fixes.sh"

run_step "purple" "Applying Image Info" \
         "${PROJECT_SETUP}/shared/02-image-info.sh"

run_step "green" "Signing Image Container and Kernel" \
         "${PROJECT_SETUP}/shared/03-signing.sh"

run_step "blue" "Regenerating Initramfs" \
         "${PROJECT_SETUP}/shared/04-initramfs.sh"

run_step "yellow" "Post Build Setup" \
         "${PROJECT_SETUP}/shared/05-post-setup.sh"

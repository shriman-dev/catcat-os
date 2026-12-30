#!/usr/bin/env bash
set -euo pipefail
umask 0022
source "${PROJECT_SHLIB}"
STAGE="${IMG_FLAVOR^^}: "

"${PROJECT_SETUP}/shared/00-setup-base.sh"

setup_heading "Build Stage - ${STAGE%:*} | Image - ${IMAGE_NAME}:${IMG_FLAVOR}"

run_step "purple" "Applying Image Info" \
         "${PROJECT_SETUP}/shared/02-image-info.sh"

run_step "green" "Signing Image Container and Kernel" \
         "${PROJECT_SETUP}/shared/03-signing.sh"

run_step "blue" "Regenerating Initramfs" \
         "${PROJECT_SETUP}/shared/04-initramfs.sh"

run_step "yellow" "Post Build Setup" \
         "${PROJECT_SETUP}/shared/05-post-setup.sh"

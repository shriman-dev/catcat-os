#!/usr/bin/env bash
source "${BUILD_SCRIPT_LIB}"
set -euo pipefail

log "INFO" "Defining packages..."

DESKTOP_EXTRAS=(
    # Shell setup
    ##lsd zellij
    "nu"
    "zsh"
    "++grex"
    "yazi" # From terra

    # Secure
    #bubblejail
    "++hblock"
    #"opensnitch" # From terra

    # Monitoring Tools
    #"htop" "btop"
    "wireshark"
    "bandwhich" # From terra
    "amdgpu_top" # From terra

    # Disk Operations and Analyze
    #ncdu dua-cli duf
    "fio"

    # Backup, Archive, Encryption and Compression
    ##borgbackup zsync fscrypt
    "rclone"
    "syncthing"
    "archivemount"
    "cryfs"
    "gocryptfs"

    # Parallelization and Testing
    "s-tui"
    "stress-ng"
    "hyperfine"
    "parallel"
    "memtester"

    # More Terminal Tools
    ##ydotool
    "yt-dlp"
    "kpcli"
#    "$(rpm_dl 'watchexec' 'watchexec/watchexec' 'x86_64-unknown-linux-gnu\.rpm$')"

    # Fun Terminal Tools
    "sl"
    "neo"
    "cava"
    "oneko"
    "cowsay"
    "cbonsai"
    "cmatrix"
    "asciinema"
    "fortune-mod"
    "asciiquarium"
    "++pipes-sh"
    #"++chess-tui"

    # Dev Tools
    ##criu criu-amdgpu-plugin ptyxis ghostty lazygit
    "pv" # tool for monitoring the progress of data through a pipeline
    "glow"
    "uv"
    "neovim"
    #"++llama-cpp"
    "moreutils"
    "ShellCheck"
    "zed-preview" # From terra

    # Android Tools
    "scrcpy" # From terra
    "android-tools"

    # waydroid stuff
    "cage"         # Runs a single, maximized application
    "waydroid"
    "wlr-randr"
    "++waydroid_setup"

    # File Manage Stuff
    "nemo"
    "nemo-python"
    "nemo-preview"
    "nemo-emblems"
    "nemo-extensions"
    "nemo-search-helpers"
    "folder-color-switcher-nemo"
    "rom-properties-gtk4" # From terra
    "rom-properties-utils" # From terra

    # Extra Gnome Apps
    "awf-gtk2"
    "awf-gtk3"
    "awf-gtk4"
    "libadwaita"
    "gtk4-devel-tools"
    "gtk3-devel"

    # Virtualization
    ##virt-manager gnome-boxes
    "qemu"
    "qemu-img"
    "qemu-kvm"
    "quickemu"
    "edk2-ovmf"
    "edk2-tools"
    "genisoimage"
    "socat"
    "spice-gtk-tools"
    "swtpm"
    "swtpm-tools"
    "podman-machine"
    "ls-iommu" # From terra

    # Gaming packages
    ##coolercontrol mfancontrol liquidctl lsfg-vk
    ##fluidsynth gamemode gamescope goverlay lutris mangohud vkBasalt
    "input-remapper"
    "antimicrox"

    # Gaming Deps
    "openrgb"
    "openrgb-udev-rules"
    "libratbag-ratbagd" # DBus daemon to access programmable input devices, mainly gaming mice
    #"lact" # From terra
    #"lsfg-vk" # From terra

    # Extras deps
    "++extras"
    "espeak-ng"
    "solaar-udev" # Udev rules for Logitech wireless receivers
#    "rocm"
#    "rocm-core"
#    "rocm-hip"
#    "rocm-opencl"
#    "rocminfo"
#    "rocm-clinfo"
#    "rocm-smi"
#    "hipblas"
#    "hipblaslt"
)

DESKTOP_COMMON=(
    # Secure
    "firewall-config"
    "usbguard-notifier"

    # Monitoring Tools
    "powertop"
    "powerstat"
    "lm_sensors"

    # Info Helper
    ##hwinfo
    "inxi"
    "tealdeer"
    "mediainfo"

    # Disk Operations and Analyze
    "gparted"
    "exfatprogs"
    "gnome-disk-utility"

    # WM tools
    "wmctrl"
    "wl-clipboard"

    # More Terminal Tools
    ##poppler # pdf rendering library
    "axel"
    "aria2"
    "ddcutil"
    "brightnessctl"

    # Dev Tools
    "git"
    "curl"
    "micro"
    "inotify-tools"

    # Android Tools
    "android-tools"

    # Containers
    "distrobox"
    "podman-compose"
    "podman"
    "buildah"
    "udica"

    # File Manage Stuff
    "sushi"
    "nautilus-python"
    "nautilus-gsconnect"
    "nautilus-extensions"

    # Gnome Apps and Extensions
    "xed"
#    "menulibre"
    "gnome-tweaks"
    "dconf-editor"
    "gnome-software"
    "gnome-system-monitor"
#    "gnome-shell-extension-hanabi" # from ublue-os/bazzite
    "gnome-shell-extension-common"
    "gnome-shell-extension-gsconnect"

    # Theming Deps
    #"adwaita-gtk2-theme"
    #"gnome-themes-extra"
    "gtk-murrine-engine"
    "gtk2-engines"
    "sassc"
    "qt5ct"
    "qt6ct"
    "kvantum"
    "kvantum-qt5"
    "gnome-menus"
    "glib2-devel"
    "libgtop2"
    "libappindicator-gtk3"
    "adwaita-fonts-all"
    "google-noto-fonts-all"
    "fontawesome-fonts-all"

    # Yubikey Deps
    "pam-u2f"
    "pam_yubico"
    "pamu2fcfg"
    "yubikey-manager"

    # Needed Deps
    "yad"
    "zenity"
    "libmtp"
    "gvfs-mtp"
    "gvfs-fuse"
    "i2c-tools"
    "steam-devices"
    "grub2-tools-extra"
    "libcamera"
    "libcamera-ipa"
    "libcamera-tools"
    "libcamera-gstreamer"
    "libimobiledevice-utils"
    "pipewire-plugin-libcamera"
)

COMMON=(
    # Shell setup
    "fish"
    "bash-completion"
    "bash-color-prompt"
    "$(rpm_dl 'fastfetch' 'fastfetch-cli/fastfetch' 'linux-amd64\.rpm$')"
    "starship" # From terra
    "fzf"
    "bat"
    "eza"
    "zoxide"
    "ripgrep"
    "fd-find"
    "tmux"

    # Secure
    "firewalld"
    "usbguard"
    "sbsigntools" # Tools to add signatures to efi binaries and drivers
    "setools-console"
    "dnscrypt-proxy"

    # Monitoring Tools
    "htop"
    "procs"
    "nethogs"
    "tcpdump"
    "traceroute"
    "$(rpm_dl 'bottom' 'ClementTsang/bottom' 'x86_64\.rpm$' 'musl')"

    # Info Helper
    "which"
    "lshw"
    #"smartmontools"

    # Disk Operations and Analyze
    #dmraid
    "parted"
    "hdparm"
    "nvme-cli"
    "gdu"
    "++btdu"
    "compsize"

    # Backup, Archive. Encryption and Compression
    "++buttersnap"
    "rsync"
    "unrar"
    "unzip"
    "7zip"
    "7zip-standalone-all"
    "zstd"

    # More Terminal Tools
    "jq"
    "yq"
    "gum"
    "just"
    "tree"
    "kmscon"
    "kmscon-gl"

    # Performance Tuning
    "tuned"

    # Networking
    "iwd"
    "openssl"
    "wireguard-tools"

    # Firmware
    "fwupd"
    "fwupd-efi"
    "fwupd-plugin-flashrom"
    "fwupd-plugin-modem-manager"
    "fwupd-plugin-uefi-capsule-data"

    # Exrtas
    "++ucat_setup"

    # Needed Deps
    #cosign
    "apr" # Apache Portable Runtime C library
    "apr-util"
    #"greenboot" # Automate rollbacks to the last known working state
    "newt" # Library for windows and widgets in terminal
    "bootc"
    "gettext" # Libraries for localized translated messages
    "lsb_release" # os-release
    "dnf5-plugins"
)

rpm_repos enable
kernel_add
pkgs_hwaccel
pkgs_install "All Desktop" "${COMMON[@]}" "${DESKTOP_COMMON[@]}" "${DESKTOP_EXTRAS[@]}"
rpm_repos disable

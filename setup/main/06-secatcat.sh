#!/usr/bin/env bash
source "${BUILD_SCRIPT_LIB}"
set -xeuo pipefail

#############################
# Boot, Services and System #
#############################
log "INFO" "Checking dracut blacklist"
check_file_presence /usr/lib/dracut/dracut.conf.d/99-omit-firewire-thunderbolt.conf

log "INFO" "Checking modprobe blacklist"
check_file_presence /usr/lib/modprobe.d/secureblue.conf
check_file_presence /usr/lib/modprobe.d/secureblue-framebuffer.conf

log "INFO" "Checking sysctl configuration"
check_file_presence /usr/lib/sysctl.d/99-catcat-sysctl.conf

log "INFO" "Stop unneeded daemons dynamically"
# Avahi daemon to stop when unneeded
mkdir -vp /usr/lib/systemd/system/avahi-daemon.{service.d,socket.d}
echo "[Unit]
StopWhenUnneeded=true" \
        | tee /usr/lib/systemd/system/avahi-daemon.{service.d,socket.d}/stop-when-unneeded.conf

log "INFO" "Disabling coredump for better security and performance"
mkdir -vp /usr/lib/systemd/{system,user}.conf.d
#echo 'ulimit -S -c 0' >> /etc/profile
echo "# Disable coredump
fs.suid_dumpable=0
kernel.core_pattern=|/bin/false" > "/etc/sysctl.d/99-disable-coredump.conf"

echo "# Disable coredump
* hard core 0
* soft core 0" > "/etc/security/limits.d/disable-coredump.conf"

echo "[Manager]
DumpCore=no" | tee /usr/lib/systemd/{system,user}.conf.d/disable-coredump.conf


sed -i -Ee 's|^[#[:space:]]*Storage=.*|Storage=none|' \
        -e 's|^[#[:space:]]*ProcessSizeMax=.*|ProcessSizeMax=0|' \
        -e 's|^[#[:space:]]*ExternalSizeMax=.*|ExternalSizeMax=0|' \
        "/usr/lib/systemd/coredump.conf"

log "INFO" "All Done."

# Configure Chrony
##################
log "INFO" "Configuring chrony NTP servers"
# Update chronyd
echo 'OPTIONS="-F1 -r"' > /etc/sysconfig/chronyd # for x86_64
#echo 'OPTIONS="-F2 -r"' /etc/sysconfig/chronyd # for aarch

# 30 days retention period for files in directory: /var/lib/chrony
echo "d /var/lib/chrony 0755 chrony chrony 30d" > /etc/tmpfiles.d/chrony.conf

log "INFO" "Chrony Configuration done."


###########
# Network #
###########
log "INFO" "Checking MAC randomization and dynamic IPv6 address generation"
#ethernet.cloned-mac-address=random
check_file_presence "/usr/lib/NetworkManager/conf.d/mac-randomization.conf" \
                    "/usr/lib/NetworkManager/conf.d/privacy_ext_ipv6.conf"

# Harden SSH
log "INFO" "Checking harden SSH configuration"
check_file_presence "/etc/ssh/sshd_config.d/catcat-ssh.conf"

# Ad/Malware blocking
log "INFO" "Adding support for Ad/Malware blocking"
# Install dnscrypt-proxy if not installed
#####

# Enable localdns
log "INFO" "Enabling localdns"
check_file_presence "/etc/${PROJECT_NAME}/localdns.d/config.json"

bash -xeu /usr/bin/localdnsctl -v --switch-backend dnscrypt
LOCALDNS_CACHE="${BUILD_CACHE_DIR}/fetched/localdns" \
bash -xeu /usr/bin/localdnsctl -v --setup store

# Remove symlinked resolv conf in post setup
[[ -L /etc/resolv.conf ]] && log "WARN" "/etc/resolv.conf is a symlink, remove it in post setup"
log "INFO" "Network setup done."

######################################################
# File Permissions, Users, Groups and Authentication #
######################################################
# Set right perms to sudoers.d
log "INFO" "Setting right permissions to sudoers.d"
find "/etc/sudoers.d" -type d -exec chmod -v 0750 {} +
find "/etc/sudoers.d" -type f -exec chmod -v 0440 {} +

# Harden login.defs with file creation perms set to 640 via umask 027 and increased cost of hashing
log "INFO" "Improving settings in login.defs"
sed -i -Ee 's|^UMASK([[:space:]]+).*|UMASK\1027|' \
        -e 's|^YESCRYPT_COST_FACTOR([[:space:]]+).*|YESCRYPT_COST_FACTOR\18|' "/etc/login.defs"

# Password fail lock
log "INFO" "Enabling password fail lock"
sed -i -Ee 's|^[#[:space:]]*audit$|audit|' \
        -e 's|^[#[:space:]]*deny =.*|deny = 5|' \
        -e 's|^[#[:space:]]*unlock_time =.*|unlock_time = 86400|' \
        -e 's|^[#[:space:]]*even_deny_root$|even_deny_root|' "/etc/security/faillock.conf"

# Password quality check
log "INFO" "Improving password quality checks"
sed -i -Ee 's|^[#[:space:]]*minlen =.*|minlen = 12|' \
        -e 's|^[#[:space:]]*dictcheck =.*|dictcheck = 1|' \
        -e 's|^[#[:space:]]*usercheck =.*|usercheck = 1|' \
        -e 's|^[#[:space:]]*usersubstr =.*|usersubstr = 5|' \
        -e 's|^[#[:space:]]*enforcing =.*|enforcing = 0|' "/etc/security/pwquality.conf"

# After User Login
###############
log "INFO" "Checking autostart desktop file that mutes mic on user login"
check_file_presence "/etc/xdg/autostart/mute-mic.desktop"

######################
# Package Management #
######################

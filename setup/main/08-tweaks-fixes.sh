#!/usr/bin/env bash
source "${PROJECT_SHLIB}"
set -xeuo pipefail

# TWEAKS
log "INFO" "Applying system tweaks"

# Rpm-ostreed auto update policy to be none
log "INFO" "Updating update policy"
sed -i -E "s|^[#[:space:]]*AutomaticUpdatePolicy=.*|AutomaticUpdatePolicy=none|" \
           /etc/rpm-ostreed.conf

# Enable disk discard
log "INFO" "Enabling support for disk discard"
sed -i -E "s|^([[:space:]]*)[#[:space:]]*issue_discards =.*|\1issue_discards = 1|" /etc/lvm/lvm.conf

# Ignore inhabitors for suspend
#log "INFO" "Tweaking logind to ignore inhabitors for suspend"
#sed -i "s|.*SuspendKeyIgnoreInhibited=.*|SuspendKeyIgnoreInhibited=yes|" /usr/lib/systemd/logind.conf
#sed -i "s|.*MemorySleepMode=.*|MemorySleepMode=deep|" /usr/lib/systemd/sleep.conf

# Copy over logind.conf and sleep.conf for ease of access
log "INFO" "Copying over logind.conf and sleep.conf for ease of access"
mkdir -vp /etc/systemd/{logind.conf.d,sleep.conf.d}
cp -vf /usr/lib/systemd/logind.conf /etc/systemd/logind.conf.d/logind.conf.example
cp -vf /usr/lib/systemd/sleep.conf /etc/systemd/sleep.conf.d/sleep.conf.example

# PERFORMANCE TWEAKS
log "INFO" "Applying performance tweaks"
# Configure zram and reduce ram consumption by disabling unneeded process
check_file_presence /usr/lib/systemd/zram-generator.conf
check_file_presence /usr/lib/sysctl.d/99-catcat-perf.conf

# Disable ibus (causes input lag when selected)
#chmod -v 000 /usr/bin/ibus
#chmod -v 000 /usr/bin/ibus-daemon
#chmod -v 000 /usr/bin/ibus-setup
#chmod -v 000 /usr/libexec/evolution-source-registry
#chmod -v 000 /usr/libexec/evolution-addressbook-factory
#chmod -v 000 /usr/libexec/evolution-calendar-factory
#chmod -v 000 /usr/libexec/evolution-data-server/evolution-alarm-notify
log "INFO" "Reducing ram consumption by disabling unneeded processes"
restore_point="/etc/${PROJECT_NAME}/restore-point"
mkdir -vp "${restore_point}"/{xdg-autostart,systemd-{system,user},dbus-services}

chmod -v 000 /usr/libexec/gsd-printer || true
chmod -v 000 /usr/libexec/gsd-sharing || true
chmod -v 000 /usr/libexec/gsd-wacom || true
chmod -v 000 /usr/libexec/goa-daemon || true
chmod -v 000 /usr/libexec/goa-identity-service || true

sed -i '/Restart=on-failure/d' /usr/lib/systemd/user/org.gnome.SettingsDaemon.Wacom.service || true
sed -i '/Restart=on-failure/d' /usr/lib/systemd/user/org.gnome.SettingsDaemon.Sharing.service || true
log "INFO" "System tweaks applied"

# FIXES
log "INFO" "Applying system fixes"
# Fix if dconf user profile does not exists or is not configured for distro db
if [[ ! -f "/etc/dconf/profile/user" ]]; then
    ensure_dir "$(dirname -- "/etc/dconf/profile/user")"
    echo "user-db:user
system-db:local
system-db:site
system-db:distro" > "/etc/dconf/profile/user"
elif ! grep -xF -- "system-db:distro" "/etc/dconf/profile/user"; then
    echo "system-db:distro" >> "/etc/dconf/profile/user"
fi

# Fix issues caused by ID no longer being fedora
log "INFO" "Fixing issues caused by ID no longer being fedora"
sed -i -E 's|^[#[:space:]]*EFIDIR=.*|EFIDIR="fedora"|' /usr/sbin/grub2-switch-to-blscfg

# Fix grub2-mkconfig failing on root(/) composefs
sed -i -E 's|^GRUB_DEVICE=.*|GRUB_DEVICE="`${grub_probe} --target=device /sysroot`"|' \
          /usr/bin/grub2-mkconfig


# Fix librewolf/firefox delayed launch issue
#log "INFO" "Fixing librewolf/firefox delayed launch issue"
#'/^hosts:/ s/mdns4_minimal/myhostname &/'
#sed -i '/^hosts:/ s/myhostname//; /^hosts:.*files\s\+myhostname/! s/mdns4_minimal/myhostname &/' /etc/nsswitch.conf

# Fix iso installation failing for the reason just package having CN readme
if rpm -q just; then
    rm -v /usr/share/doc/just/README.*.md
fi

log "INFO" "System fixes applied"

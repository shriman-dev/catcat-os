#!/usr/bin/env bash
need_root() {
    [[ ${EUID} -eq 0 ]] || die "This operation requires root privileges"
}

exit_if_root() {
    [[ ${EUID} -eq 0 ]] && die "Cannot run as root"
    [[ "${USER}" == "gdm" ]] && die "Cannot run as gdm user"
    [[ "${HOME}" =~ (/run/gdm|/var/lib/gdm) ]] && die "Cannot run as gdm user"
}

has_cmd() {
  command -v "${1}" >/dev/null 2>&1
}

check_container() {
    if [[ -f /.dockerenv || -f /run/.containerenv ]]; then
        return 0
    fi
    return 1
}

run_as_users() {
    local cmd="${1}"; shift
    local args tmp_cmd run_cmd running_users=() _id some_user _rc=0
    tmp_cmd="$(mktemp)"
    args=("$@")

    [[ -n "${cmd}" ]] || { err "Provide command"; return 1; }

    if declare -F "${cmd}" >/dev/null; then
        run_cmd="${tmp_cmd}"
        {
            printf '%s\n' '#!/usr/bin/env bash'
            printf '%s\n' 'source /usr/lib/catcat-os/bash-lib.sh'
            declare -f "${cmd}"
            printf '%s "$@"\n' "${cmd}"
        } > "${run_cmd}"
        chmod ${_vb:+-v} 755 "${run_cmd}"
    elif type -f "${cmd}" >/dev/null; then
        run_cmd="${cmd}"
    else
        die "Not an executable or a shell function: ${cmd}"
    fi

    readarray -t running_users < <(find "/run/user" -mindepth 1 -maxdepth 1 -type d)
    for _id in "${running_users[@]}"; do
        _id="$(basename -- "${_id}")"
        some_user="$(id -un "${_id}")"
        if [[ ! "${some_user}" =~ ^(root|gdm)$ ]]; then
            log "DEBUG" "Running given command as user: ${some_user}"
            runuser -u "${some_user}" -- bash -c 'exec "$@"' _ "${run_cmd}" "${args[@]}" ||
                { err "Command failed for user: ${some_user}"; _rc=1; }
        fi
    done
    rm -f "${tmp_cmd}"
    return "${_rc}"
}

notify_users() {
    local running_users=() _id some_user _rc=0
    if systemctl is-active display-manager; then
        readarray -t running_users < <(find "/run/user" -mindepth 1 -maxdepth 1 -type d)
        for _id in "${running_users[@]}"; do
            _id="$(basename -- "${_id}")"
            some_user="$(id -un "${_id}")"
            log "DEBUG" "Sending notification to user: ${some_user}"
            runuser -u "${some_user}" -- \
                env DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${_id}/bus" \
                notify-send -i "${1}" -a "${2}" "${3}" "${4}" ||
                    { err "Notification send failed for user: ${some_user}"; _rc=1; }
        done
    else
        err "Notification failed: display-manager was not running"; return 1
    fi
    return "${_rc}"
}

retry_cmd() {
    local cmd max_attempts=5 sleep_time=2 attempt=1 _rc=0
    cmd=("$@")

    [[ ${#cmd[@]} -eq 0 ]] && { err "Provide command"; return 1; }

    while [[ ${attempt} -le ${max_attempts} ]]; do
        "${cmd[@]}" && return 0

        _rc=$?
        attempt=$(( attempt + 1 ))

        # Do not retry if killed by signal: Ctrl-C / SIGTERM
        if [[ ${_rc} -gt 128 ]]; then
            return "${_rc}"
        fi
        if [[ ${attempt} -le ${max_attempts} ]]; then
            sleep "${sleep_time}"
        fi
    done
    return "${_rc}"
}

cmd_test_timer() {
    local endt totaltime
    if [[ -n "${_cmd_test_timer_start}" ]]; then
        endt=$(( EPOCHSECONDS - _cmd_test_timer_start ))
        totaltime="$(printf "%02d:%02d:%02d\n" $((endt/3600)) $((endt%3600/60)) $((endt%60)))"
        echo "${totaltime}"
    fi
}

# Quiet mode handling function
_quiet_exec() {
    local cmd
    cmd=("$@")

    [[ ${#cmd[@]} -eq 0 ]] && { err "Provide command"; return 1; }

    if [[ ${QUIET} == true ]]; then
        "${cmd[@]}" >/dev/null 2>&1
    else
        "${cmd[@]}"
    fi
}

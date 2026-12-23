#!/usr/bin/env bash
ensure_file() {
    local _file
    for _file in "$@"; do
        if [[ ! -f "${_file}" ]]; then
            touch "${_file}" || { err "Failed touch file: ${_file}"; return 1; }
        fi
    done
}

ensure_dir() {
    local _dir
    for _dir in "$@"; do
        if [[ ! -d "${_dir}" ]]; then
            mkdir ${_vb:+-v} -p -- "${_dir}" ||
                { err "Failed create directory: ${_dir}"; return 1; }
        fi
    done
}

check_file_presence() {
    local _file
    for _file in "$@"; do
        if [[ -f "${_file}" ]]; then
            log "DEBUG" "File exists: ${_file}"
        else
            err "File does not exist: ${_file}"; return 1
        fi
    done
}

check_dir_presence() {
    local _dir
    for _dir in "$@"; do
        if [[ -d "${_dir}" ]]; then
            log "DEBUG" "Directory exists: ${_dir}"
        else
            err "Directory does not exist: ${_dir}"; return 1
        fi
    done
}

# Checks if last modification time of file/directory is older than a specified seconds
is_older_than() {
    local target_path threshold_sec target_mtime_sec current_time_sec _target_aged_sec
    target_path="${1%/}"
    threshold_sec=${2}

    [[ -e "${target_path}" ]] || { err "Does not exist: ${target_path}"; return 1; }
    test_int "${threshold_sec}" || { err "Not an integer: ${threshold_sec}"; return 1; }

    target_mtime_sec=$(stat -c "%Y" "${target_path}")
    current_time_sec=${EPOCHSECONDS}
    _target_aged_sec=$(( current_time_sec - target_mtime_sec ))

    if [[ ${_target_aged_sec} -gt ${threshold_sec} ]]; then
        return 0
    else
        return 1
    fi
}

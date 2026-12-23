#!/usr/bin/env bash

# Toggle trace and untrace
toggle_trace() {
    if [[ $- != *x* ]]; then
        __toggle_trace__=true
        set -x
    elif [[ ${__toggle_trace__:-} == true ]]; then
        set +x
        unset __toggle_trace__
    fi
}

toggle_untrace() {
    if [[ $- == *x* ]]; then
        __toggle_untrace__=true
        set +x
    elif [[ ${__toggle_untrace__:-} == true ]]; then
        set -x
        unset __toggle_untrace__
    fi
}

# Logging with optional verbose output
# Disable log message tracing by running in subshell
log() {
    { toggle_untrace; } 2>/dev/null
    local level="${1^^}" color; shift
    local msg="$*" datetime=""

    [[ ${QUIET} == true && ! "${level}" =~ ^(ERROR|FATAL)$  ]] && return 0
    [[ ${LOG_VERBOSITY} -ge 3 ]] && datetime="$(printf '%([%Y-%m-%d %H:%M:%S])T \n')"

    case "${level}" in
        INFO)  [[ ${LOG_VERBOSITY} -ge 1 ]] || return 0; color="${green}"  ;;
        NOTE)  [[ ${LOG_VERBOSITY} -ge 1 ]] || return 0; color="${blue}"   ;;
        WARN)  [[ ${LOG_VERBOSITY} -ge 1 ]] || return 0; color="${yellow}" ;;
        DEBUG) [[ ${LOG_VERBOSITY} -ge 2 ]] || return 0; color="${cyan}"   ;;
        ERROR) [[ ${LOG_VERBOSITY} -ge 0 ]] || return 0; color="${red}"    ;;
        FATAL) [[ ${LOG_VERBOSITY} -ge 0 ]] || return 0; color="${red}"    ;;
        *)     return 1 ;;
    esac

    printf "%s\n"  "${bold}${datetime}${color}[${level}]${noc} ${msg}"
    { toggle_untrace; } 2>/dev/null
}

# Error handling with optional pre-exit function call
die() {
    local pre_exit_hook="${2:-}"
    [[ -n "${pre_exit_hook}" ]] && { ${pre_exit_hook} || true; }
    log "FATAL" "${1}" >&2; exit 1
}

err() { log "ERROR" "${1}" >&2; }

# Checks the exit status of the last command
last_cmd_status() {
    local exit_code="${?}"
    local mode="die"
    local msg=""

    [[ ${exit_code} -eq 0 ]] && {
        #log "DEBUG" "Last command succeeded with exit code ${exit_code}"
        return 0
    }

    case "${1:-}" in
        err)
            mode="${1}"
            msg="${2:-"Command failed with exit code: ${exit_code}"}"
            ;;
        die)
            mode="${1}"
            msg="${2:-"Command failed with exit code: ${exit_code}"}"
            ;;
        "")
            mode="die"
            msg="Command failed with exit code: ${exit_code}"
            ;;
        *)
            mode="die"
            msg="${1:-"Command failed with exit code: ${exit_code}"}"
            ;;
    esac

    "${mode}" "${msg}"
    return "${exit_code}"
}

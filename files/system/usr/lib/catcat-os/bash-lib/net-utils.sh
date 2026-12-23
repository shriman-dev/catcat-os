#!/usr/bin/env bash
check_network_metered() {
    local conn
    conn=$(nmcli -t -f STATE,CONNECTION device | awk '/^connected:/ && !/:lo/ {print; exit}')

    [[ -n "${conn}" ]] || return 1

    nmcli -t -f connection.metered connection show "${conn#*:}" | grep -- ':yes'
}

check_network_connection() {
    log "DEBUG" "Checking network connectivity..."
    retry_cmd ping -c 1 -W 2 9.9.9.9 >/dev/null 2>&1 && {
        log "DEBUG" "Success: Network is online"
        return 0
    }
    log "DEBUG" "Failure: Network is offline"
    return 1
}

curl_fetch() { retry_cmd curl -fsS --retry 5 "${1}"; }

curl_get() { retry_cmd curl -fLsS --retry 5 -o "${1}" "${2}"; }

aria_get() {
    local out_file="${1}" url="${2}"

    retry_cmd aria2c --quiet \
                     --continue=true \
                     --file-allocation=none \
                     --max-connection-per-server=16 \
                     --split=16 \
                     --min-split-size=1M \
                     --max-tries=5 \
                     --auto-file-renaming=false \
                     --allow-overwrite=true \
                     --out="$(basename -- "${out_file}")" \
                     --dir="$(dirname -- "${out_file}")" \
                     "${url}"
}

oget() {
    local downloader dest_file url temp_file mode

    case "${1:-}" in
        aria) downloader="aria_get"; shift ;;
        curl) downloader="curl_get"; shift ;;
        *) { has_cmd aria2c && downloader="aria_get"; } || downloader="curl_get" ;;
    esac

    [[ -n "${1:-}" && -n "${2:-}" ]] || { err "usage: oget [aria|curl] DEST_FILE URL"; return 1; }

    dest_file="${1}"
    url="${2}"
    temp_file="$(mktemp -- "${dest_file}.XXXXXXXXXXXXXXX")" || return 1

    (
        # Drop the partial download and any aria2c control file on interrupt or termination
        trap 'rm -f -- "${temp_file}" "${temp_file}.aria2"; exit 1' INT TERM ERR
        "${downloader}" "${temp_file}" "${url}" || exit 1
    ) || {
        rm -f -- "${temp_file}" "${temp_file}.aria2"
        err "Download failed: ${url}"; return 1
    }

    mode="$(printf '%o' $((0666 & ~0$(umask))))"
    chmod ${_vb:+-v} -- "${mode}" "${temp_file}" &&
    mv ${_vb:+-v} -f -- "${temp_file}" "${dest_file}"
}

ocurl() { oget curl "${1}" "${2}"; }

ensure_repo() {
    [[ -d "${2}/.git" ]] && return 0
    ensure_dir "$(dirname -- "${2}")"
    git clone --depth 1 "${1}" "${2}"
}

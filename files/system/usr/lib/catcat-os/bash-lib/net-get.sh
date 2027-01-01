#!/usr/bin/env bash
get_ghpkg_url() {
    local repo="${1}" include_pattern="${2:-}" exclude_pattern="${3:-}" sha="${4:-}"
    local gh_api="https://api.github.com/repos/${repo}/releases/latest"
    local jq_filter='.assets[] | select(.name | test($inc) and (if $exc != "" then test($exc)
            | not else true end)).browser_download_url'

    if [[ -n "${GHPKG_VERSION:-}" ]]; then
        gh_api="https://api.github.com/repos/${repo}/releases/tags/${GHPKG_VERSION}"
    elif [[ ${GHPKG_PRERELEASE:-0} -eq 1 ]]; then
        gh_api="https://api.github.com/repos/${repo}/releases?per_page=10"
        jq_filter='map(select(.prerelease == true)) | (first // empty) | '"${jq_filter}"
    fi

    [[ -n "${JQ_FILTER:-}" ]] && jq_filter="${JQ_FILTER}"

    local ii response url digest
    for ii in {1..3}; do
        { toggle_untrace; } 2>/dev/null
        response="$(curl_fetch "${gh_api}")" || { sleep 1; continue; }
        { toggle_untrace; } 2>/dev/null
        url=$(jq -r --arg inc "${include_pattern}" --arg exc "${exclude_pattern}" \
                    "${jq_filter}" <<< "${response}") || { sleep 1; continue; }
        if [[ -n "${url}" && "${url}" != "null" ]]; then
            if [[ -n "${sha}" ]]; then
                jq_filter="${jq_filter%.browser_*}.digest"
                digest=$(jq -r --arg inc "${include_pattern}" --arg exc "${exclude_pattern}" \
                               "${jq_filter}" <<< "${response}")
                printf '%s\n%s\n' "${url}" "${digest#*:}"
            else
                printf '%s\n' "${url}"
            fi
            return 0
        fi
        sleep 1
    done

    err "Max attempts reached..."
    die "Unable to retrieve latest package URL from repo: ${repo}"
}

place_executable() {
    local find_exec_dir="${1}" exec_name="${2}" bin_dir="${BIN_DIR:-"/usr/bin"}"
    local candidates=() found_execs=() _exec
    local exec_types="(application|text)/x-(.*executable|elf|.*script|.*python|perl|ruby)"
    readarray -t candidates < <(find "${find_exec_dir}" -type f -name "${exec_name}")

    for _exec in "${candidates[@]}"; do
        file --mime "${_exec}" | grep -qE -- "${exec_types}" && found_execs+=("${_exec}")
    done

    [[ ${#found_execs[@]} -eq 0 ]] && die "No executable found: ${exec_name}"
    [[ ${#found_execs[@]} -gt 1 ]] &&
        die "More than 1 executable with same name\n$(printf '%s\n' "${found_execs[@]}")"

    # When called inside get_ghpkg use pkg_name
    [[ -n "${pkg_name:-}" ]] && exec_name="${pkg_name}"

    log "DEBUG" "Placing executable: ${bin_dir}/${exec_name}"
    ensure_dir "${bin_dir}"
    cp ${_vb:+-v} -f -- "${found_execs[0]}" "${bin_dir}/${exec_name}"
    chmod ${_vb:+-v} +x -- "${bin_dir}/${exec_name}"
}

get_ghpkg() {
    local bin_dir="${BIN_DIR:-/usr/bin}" libexec_dir="${LIBEXEC_DIR:-"/usr/libexec"}"
    local pkg_name pkg_repo pkg_regx pkg_negx="musl" overwrite=0 islibexec=0 direct_bin=0
    while [[ $# -gt 0 ]]; do
        case ${1} in
            --name)    pkg_name="${2}"; shift 2   ;; # Set package name
            --repo)    pkg_repo="${2}"; shift 2   ;; # GitHub repo (owner/repo)
            --regx)    pkg_regx="${2}"; shift 2   ;; # Filter release assets by regex
            --negx)    pkg_negx="${2}"; shift 2   ;; # Exclude assets matching by regex
            --rawbin)  direct_bin=1   ; shift 1   ;; # Install a binary directly from gh release
            --libexec) islibexec=1    ; shift 1   ;; # Install package contents into libexec
            --force)   overwrite=1    ; shift 1   ;; # Overwrite package
            *)         die "Unknown option: ${1}" ;;
        esac
    done

    if [[ ${overwrite} -eq 0 ]]; then
        local lib_pkgd="${libexec_dir}/${pkg_name}"
        [[ ${islibexec} -eq 1 && -d "${lib_pkgd}" && -n "$(ls -A "${lib_pkgd}" 2>/dev/null)" ]] && {
            log "NOTE" "Package skipped - Non-empty directory exists: ${lib_pkgd}"
            return 0
        }

        [[ ${islibexec} -eq 0 && -x "${bin_dir}/${pkg_name}" ]] && {
            log "NOTE" "Package skipped - Executable exists: ${bin_dir}/${pkg_name}"
            return 0
        }
    fi

    # Retrieve metadata
    local pkg_vals=() pkg_url pkg_sha pkg_archive

    readarray -t pkg_vals < <(get_ghpkg_url "${pkg_repo}" "${pkg_regx}" "${pkg_negx}" "sha")
    [[ ${#pkg_vals[@]} -eq 0 ]] && die "Unable to retrieve latest package URL from repo: ${pkg_repo}"

    pkg_url="${pkg_vals[0]}"
    pkg_sha="${pkg_vals[1]}"
    pkg_archive="${TMP_DIR:-"/tmp/get_ghpkg"}/${pkg_name}/$(basename -- "${pkg_url}")"

    ensure_dir "$(dirname -- "${pkg_archive}")"
    oget "${pkg_archive}" "${pkg_url}"

    # Verify checksum with retries
    if [[ -n "${pkg_sha}" && "${pkg_sha}" != "null" ]]; then
        for ii in {0..3}; do
            sha256sum --strict -c <<< "${pkg_sha}  ${pkg_archive}" && break

            [[ ${ii} -eq 3 ]] &&
                die "Max attempts reached, package checksum verification failed: ${pkg_name}"

            err "Checksum mismatch for package: ${pkg_name}"
            log "INFO" "Retrying ${ii}..."
            rm "${pkg_archive}"
            sleep 0.5
            oget "${pkg_archive}" "${pkg_url}"
        done
        unset ii
    else
        log "WARN" "Checksum verification skipped, package digest unavailable in repo: ${pkg_repo}"
    fi

    # Install a binary directly from gh release
    if [[ ${direct_bin} -eq 1 ]]; then
        place_executable "$(dirname -- "${pkg_archive}")" "$(basename -- "${pkg_url}")"
        return 0
    fi

    # Extract and install
    unarchive "${pkg_archive}" "${pkg_archive}.extract" || die "Failed to extract package"
    # Detect populated directories
    readarray -t auto_fold_dir < <(sub_populated_dirs "${pkg_archive}.extract")

    [[ -n "${auto_fold_dir[0]}" ]] || die "No package directory found"

    if [[ ${islibexec} -eq 1 ]]; then
        log "DEBUG" "Copying contents of ${auto_fold_dir[0]} in ${libexec_dir}/${pkg_name}"
        ensure_dir "${libexec_dir}/${pkg_name}"
        ocopy "${auto_fold_dir[0]}" "${libexec_dir}/${pkg_name}"
    else
        place_executable "${auto_fold_dir[0]}" "${pkg_name}"
    fi
}

get_ghraw() {
    local destfile="" dest_dir="" repo_raw="" repo_dir="" overwrite=0 ffile
    while [[ $# -gt 0 ]]; do
        case ${1} in
            --dstf)  destfile="${2}"; shift 2   ;; # Output to a file
            --dstd)  dest_dir="${2}"; shift 2   ;; # Fetch file(s) in a directory
            --repo)  repo_raw="${2}"; shift 2   ;; # GitHub repo (owner/repo)
            --repod) repo_dir="${2}"; shift 2   ;; # Subdirectory in the repo
            --force) overwrite=1    ; shift 1   ;; # Set overwrite flag
            -f|--flist) shift; break            ;; # File or list of files to fetch
            *)       die "Unknown option: ${1}" ;;
        esac
    done
    local gh_api="https://api.github.com/repos/${repo_raw}" branch="" raw_url="" dest_path=""

    [[ $# -eq 0 ]] && die "No files to fetch"

    for ffile in "$@"; do
        dest_path="${destfile:-"${dest_dir}/${ffile}"}"

        if [[ -f "${dest_path}" && ${overwrite} -ne 1 ]]; then
            log "NOTE" "Fetch skipped - Overwrite is disabled, file exists: ${dest_path}"
            continue
        fi

        [[ -z "${branch}" ]] &&
        branch="${GIT_BRANCH:-"$(curl_fetch "${gh_api}" | jq -r '.default_branch // empty')"}"
        raw_url="https://raw.githubusercontent.com/${repo_raw}/refs/heads/${branch}"

        [[ -n "${branch}" ]] || die "No default branch found"

        ensure_dir "$(dirname -- "${dest_path}")"
        ocurl "${dest_path}" "${raw_url}/${repo_dir:+"${repo_dir}/"}${ffile}" ||
            die "Failed to fetch '${ffile}' from ${raw_url}/${repo_dir:+"${repo_dir}/"}${ffile}"
    done
}

get_fonts() {
    local font_name="${1}" font_url="${2}"
    local fonts_dir="${FONTS_DIR:-"/usr/share/fonts"}" tmpdir="${TMP_DIR:-"/tmp/get_fonts"}"
    local font_dest="${fonts_dir}/${font_name}" font_tmpd="${tmpdir}/${font_name}"
    local url_file fontfile
    [[ -z "${font_url}" ]] && font_dest="${fonts_dir}/nerd-fonts/${font_name}"

    if [[ -d "${font_dest}" && -n "$(ls -A "${font_dest}" 2>/dev/null)" ]]; then
        log "NOTE" "Font skipped - Non-empty directory exists: ${font_dest}"; return 0
    fi

    if [[ -z "${font_url}" ]]; then
        font_url="$(get_ghpkg_url 'ryanoasis/nerd-fonts' '.' 2>/dev/null | \
                        grep -i -- "/${font_name}.tar" | head -n1)"
        if [[ -z "${font_url}" ]]; then
            err "No Nerd Font with name: ${font_name}"
            die "No URL provided to get the font"
        fi
    fi
    url_file="$(basename -- "${font_url}")"
    log "DEBUG" "Adding font(s): ${font_name}"
    log "DEBUG" "From URL: ${font_url}"

    mkdir ${_vb:+-v} -p "${font_tmpd}" "${font_dest}"
    case "${font_url,,}" in
        *.zip|*.7z|*.rar| \
        *.tar.*|*.ta[rz]|*.t[glrsx]z|*.tb[rz]|*.tbz[23]|*.tlz[4hmow]|*.tz|*.tzo|*.tzst)
            oget "${tmpdir}/${url_file}" "${font_url}"
            unarchive "${tmpdir}/${url_file}" "${font_tmpd}" >/dev/null
            ;;
        *.otf|*.ttf)
            ocurl "${font_tmpd}/${url_file}" "${font_url}"
            ;;
        *.git)
            git clone --depth 1 "${font_url}" "${font_tmpd}"
            ;;
        *)
            err "Fonts can only be added from URL pointing to an archive format, font file (.otf/.ttf) or git repo (.git)"
            die "Unsupported URL: ${font_url}"
            ;;
    esac
    find "${font_tmpd}" -type f \( -name "*.otf" -o -name "*.ttf" \) | while read -r fontfile; do
        cp ${_vb:+-v} -f "${fontfile}" "${font_dest}"/
    done
}

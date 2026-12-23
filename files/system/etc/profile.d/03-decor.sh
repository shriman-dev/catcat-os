# If not running interactively, don't do anything
[[ $- == *i* ]] || return 0

if [[ -n "${DISPLAY}" ]]; then
    XCURSOR_SIZE="30"
    export XCURSOR_SIZE
fi

_lsc_colors="${HOME}/.local/share/catcat-os/LS_COLORS_DIR/catppuccin-mocha-peach"
if [[ -r "${_lsc_colors}" ]]; then
    LS_COLORS="$(< "${_lsc_colors}")"
    export LS_COLORS
fi
unset _lsc_colors

PS1='[\u@\h \W]\$ '
#exec fish

#!/usr/bin/env bash

# Color formatting
[[ -n "${black+x}"        ]] || declare -r black=$'\033[30m'
[[ -n "${white+x}"        ]] || declare -r white=$'\033[38;2;250;235;215m'
[[ -n "${red+x}"          ]] || declare -r red=$'\033[31m'
[[ -n "${green+x}"        ]] || declare -r green=$'\033[32m'
[[ -n "${yellow+x}"       ]] || declare -r yellow=$'\033[33m'
[[ -n "${blue+x}"         ]] || declare -r blue=$'\033[34m'
[[ -n "${magenta+x}"      ]] || declare -r magenta=$'\033[35m'
[[ -n "${purple+x}"       ]] || declare -r purple="${magenta}"
[[ -n "${pink+x}"         ]] || declare -r pink=$'\033[38;2;255;20;146m'
[[ -n "${cyan+x}"         ]] || declare -r cyan=$'\033[36m'

[[ -n "${darkorange+x}"   ]] || declare -r darkorange=$'\033[38;2;255;129;3m'
[[ -n "${darkgrey+x}"     ]] || declare -r darkgrey=$'\033[38;2;168;168;168m'
[[ -n "${darkgray+x}"     ]] || declare -r darkgray="${darkgrey}"
[[ -n "${lightgrey+x}"    ]] || declare -r lightgrey=$'\033[37m'
[[ -n "${lightgray+x}"    ]] || declare -r lightgray="${lightgrey}"
[[ -n "${lightred+x}"     ]] || declare -r lightred=$'\033[38;2;255;114;118m'
[[ -n "${lightgreen+x}"   ]] || declare -r lightgreen=$'\033[38;2;146;240;146m'
[[ -n "${lightyellow+x}"  ]] || declare -r lightyellow=$'\033[38;2;255;255;224m'
[[ -n "${lightblue+x}"    ]] || declare -r lightblue=$'\033[38;2;172;215;230m'
[[ -n "${lightmagenta+x}" ]] || declare -r lightmagenta="${pink}"
[[ -n "${lightcyan+x}"    ]] || declare -r lightcyan=$'\033[38;2;224;255;255m'
[[ -n "${lightpink+x}"    ]] || declare -r lightpink=$'\033[38;2;255;181;192m'

# Text formatting
[[ -n "${bold+x}"         ]] || declare -r bold=$'\033[1m'
[[ -n "${dim+x}"          ]] || declare -r dim=$'\033[2m'
[[ -n "${underline+x}"    ]] || declare -r underline=$'\033[4m'
[[ -n "${blink+x}"        ]] || declare -r blink=$'\033[5m'
[[ -n "${invert+x}"       ]] || declare -r invert=$'\033[7m'
[[ -n "${highlight+x}"    ]] || declare -r highlight="${invert}"
[[ -n "${hidden+x}"       ]] || declare -r hidden=$'\033[8m'

# Remove text formatting
[[ -n "${normal+x}"       ]] || declare -r normal=$'\033[0m'
[[ -n "${noc+x}"          ]] || declare -r noc="${normal}" # No Color
[[ -n "${unbold+x}"       ]] || declare -r unbold=$'\033[22m'
[[ -n "${undim+x}"        ]] || declare -r undim=$'\033[22m'
[[ -n "${nounderline+x}"  ]] || declare -r nounderline=$'\033[24m'
[[ -n "${unblink+x}"      ]] || declare -r unblink=$'\033[25m'
[[ -n "${uninvert+x}"     ]] || declare -r uninvert=$'\033[27m'
[[ -n "${unhide+x}"       ]] || declare -r unhide=$'\033[28m'

# To prevent err code leak
true

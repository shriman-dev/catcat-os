_check_local_config

# PATHS
set -l paths_to_add \
    "/usr/games" \
    "/gg" \
    "$HOME/.bin" \
    "$HOME/.local/bin" \
    "$HOME/.local/sbin" \
    "$HOME/.local/podman/bin" \
    "$HOME/.cargo/bin" \
    "$HOME/Android/platform-tools" \
    "$HOME/Android/cmdline-tools/bin"

for path in $paths_to_add
    if not contains -- "$path" $PATH
        test -d "$path" && set --prepend --path PATH "$path"
    end
end

#!/bin/bash
# Helium rewrites its preference files, so they can't be symlinked: merge instead.
# Close Helium before running this.
set -euo pipefail

SETTINGS_DIR="$(dirname "$(readlink -f "$0")")"
PROFILE_DIR="${1:-$HOME/.config/net.imput.helium}"

merge_settings() {
    local settings="$1" target="$2" merged
    [ -s "$target" ] || echo '{}' > "$target"
    merged="$(jq -s '.[0] * .[1]' "$target" "$settings")"
    printf '%s\n' "$merged" > "$target"
}

if [ -L "$PROFILE_DIR/SingletonLock" ] && pgrep -x helium >/dev/null; then
    echo "Helium is running, close it first" >&2
    exit 1
fi

umask 077
mkdir -p "$PROFILE_DIR/Default"
merge_settings "$SETTINGS_DIR/preferences.json" "$PROFILE_DIR/Default/Preferences"
merge_settings "$SETTINGS_DIR/local-state.json" "$PROFILE_DIR/Local State"

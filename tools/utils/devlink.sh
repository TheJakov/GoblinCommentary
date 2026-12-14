#!/usr/bin/env bash
# Switch the game between this repo (dev symlink) and a normal install.
#
#   tools/utils/devlink.sh status        what's installed right now
#   tools/utils/devlink.sh on [--force]  link the AddOns folder to this repo
#   tools/utils/devlink.sh off           remove the link (only ever a link)
#
# The AddOns folder defaults to WoW: Forever on macOS; override it with
# WOW_ADDONS=/path/to/Interface/AddOns.
set -euo pipefail

ADDON="GoblinCommentary"
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
ADDONS="${WOW_ADDONS:-/Applications/World of Warcraft/_forever_/Interface/AddOns}"
TARGET="$ADDONS/$ADDON"

status() {
    if [ -L "$TARGET" ]; then
        echo "dev link: $TARGET -> $(readlink "$TARGET")"
    elif [ -d "$TARGET" ]; then
        local v
        v=$(grep -m1 '^## Version:' "$TARGET/$ADDON.toc" 2>/dev/null | sed 's/^## Version: *//' || true)
        echo "installed copy (${v:-unknown version}): $TARGET"
    else
        echo "not installed: $TARGET"
    fi
}

case "${1:-status}" in
    status)
        status
        ;;
    on)
        [ -d "$ADDONS" ] || { echo "AddOns folder not found: $ADDONS (set WOW_ADDONS)" >&2; exit 1; }
        if [ -L "$TARGET" ]; then
            rm "$TARGET"
        elif [ -e "$TARGET" ]; then
            if [ "${2:-}" != "--force" ]; then
                echo "A real $ADDON folder is installed (CurseForge?). Use 'on --force' to move it aside." >&2
                exit 1
            fi
            # outside AddOns, so the game never sees it
            backup="$(dirname "$ADDONS")/$ADDON.bak-$(date +%Y%m%d-%H%M%S)"
            mv "$TARGET" "$backup"
            echo "moved the installed copy to $backup"
        fi
        ln -s "$REPO" "$TARGET"
        status
        echo "/reload in game to pick it up."
        ;;
    off)
        if [ -L "$TARGET" ]; then
            rm "$TARGET"
            echo "dev link removed. Install the addon from CurseForge or a release zip to play the public version."
        elif [ -e "$TARGET" ]; then
            echo "$TARGET is a real folder, not a dev link; leaving it alone."
        else
            echo "nothing to remove."
        fi
        ;;
    *)
        echo "usage: $0 [status | on [--force] | off]" >&2
        exit 2
        ;;
esac

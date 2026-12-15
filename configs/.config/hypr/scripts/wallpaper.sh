#!/usr/bin/env bash
set -euo pipefail

WALLPAPER_DIR="${HOME}/.config/hypr/wallpapers"
STATE_FILE="${XDG_CACHE_HOME:-${HOME}/.cache}/hypr/wallpaper.conf"
MODE="${1:-next}"

ensure_daemon() {
    if ! pgrep -x awww-daemon >/dev/null 2>&1; then
        awww-daemon >/dev/null 2>&1 &
        disown || true
    fi
    local i=0
    while [ "$i" -lt 30 ]; do
        if awww query >/dev/null 2>&1; then
            return 0
        fi
        sleep 0.1
        i=$((i + 1))
    done
    return 1
}

list_wallpapers() {
    [ -d "$WALLPAPER_DIR" ] || return 0
    find -L "$WALLPAPER_DIR" -maxdepth 1 -type f ! -name '.*' \
        -regextype posix-extended \
        -iregex '.*\.(jpe?g|png|webp|gif|bmp|pnm|tga|tiff?|jxl|avif)' \
        -print0 | LC_ALL=C sort -z
}

read_current() {
    local cur=""
    if [ -f "$STATE_FILE" ]; then
        cur=$(sed -n 's/^\$wallpaper = //p' "$STATE_FILE" | head -n 1 || true)
    fi
    if [ -z "$cur" ]; then
        cur=$(awww query 2>/dev/null | sed -n 's/.*currently displaying: image: //p' | head -n 1 || true)
    fi
    printf '%s' "$cur"
}

write_state() {
    local target="$1"
    local dir tmp
    dir=$(dirname "$STATE_FILE")
    mkdir -p "$dir"
    tmp=$(mktemp "${dir}/.wallpaper.conf.XXXXXX")
    printf '$wallpaper = %s\n' "$target" > "$tmp"
    mv -f "$tmp" "$STATE_FILE"
}

mapfile -d '' -t wallpapers < <(list_wallpapers)
count=${#wallpapers[@]}
if [ "$count" -eq 0 ]; then
    exit 0
fi

ensure_daemon

current=$(read_current)
current_base=""
if [ -n "$current" ]; then
    current_base=$(basename -- "$current")
fi

current_idx=-1
if [ -n "$current_base" ]; then
    for i in "${!wallpapers[@]}"; do
        if [ "$(basename -- "${wallpapers[$i]}")" = "$current_base" ]; then
            current_idx=$i
            break
        fi
    done
fi

case "$MODE" in
    apply)
        if [ "$current_idx" -ge 0 ]; then
            target="${wallpapers[$current_idx]}"
        else
            target="${wallpapers[0]}"
        fi
        ;;
    init|next)
        if [ "$current_idx" -ge 0 ]; then
            next_idx=$(( (current_idx + 1) % count ))
        else
            next_idx=0
        fi
        target="${wallpapers[$next_idx]}"
        ;;
    *)
        echo "Usage: $0 [next|init|apply]" >&2
        exit 2
        ;;
esac

awww img "$target"
write_state "$target"

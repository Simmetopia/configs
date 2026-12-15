#!/usr/bin/env bash
set -euo pipefail

clients_json=$(hyprctl clients -j)

sorted_json=$(printf '%s' "$clients_json" | jq -c '
    [
        .[]
        | select(.mapped == true)
        | . + {
            _urgent: (((.tags // []) | index("attention")) != null),
            _current: (.focusHistoryID == 0)
        }
    ]
    | sort_by([
        (if ._urgent then 0 elif ._current then 2 else 1 end),
        (.focusHistoryID // 9999)
    ])
')

count=$(printf '%s' "$sorted_json" | jq 'length')
if [ "$count" -eq 0 ]; then
    exit 0
fi

format_rows() {
    local with_icons="$1"
    printf '%s' "$sorted_json" | jq -r --argjson icons "$with_icons" '
        def pad($n):
            tostring | if length >= $n then .[:$n] else . + (" " * ($n - length)) end;

        def trunc($n):
            tostring | if length > $n then .[:($n - 1)] + "…" else . end;

        def app_name:
            ((.class // .initialClass // "app") | if . == "" then "app" else . end) as $c
            | if $c == "footclient" then "foot" else $c end;

        def icon_name:
            (app_name | ascii_downcase);

        .[]
        | (if ._urgent then "★ URGENT" elif ._current then "• current" else "" end) as $status
        | ("[ws " + ((.workspace.name // "?") | tostring) + "]") as $ws
        | (app_name | trunc(15)) as $app
        | ((.title // "") | gsub("[\r\n\t]+"; " ") | trunc(55)) as $title
        | "\($status | pad(10))  \($ws | pad(7))  \($app | pad(15))  \($title)"
          + (if $icons then "\u0000icon\u001f\(icon_name)" else "" end)
    '
}

if [[ "${1:-}" == "--dump" ]]; then
    format_rows false
    exit 0
fi

idx=$(format_rows true | fuzzel -d --index --prompt "Windows > " --width 96 --lines 18) || exit 0
if [ -z "$idx" ]; then
    exit 0
fi

addr=$(printf '%s' "$sorted_json" | jq -r --argjson idx "$idx" '.[$idx].address // empty')
if [ -n "$addr" ]; then
    hyprctl eval "hl.dispatch(hl.dsp.focus({ window = 'address:${addr}' }))" >/dev/null
fi

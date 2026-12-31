#!/bin/sh
# Verify relative links/image refs in markdown docs resolve to real
# files. Usage: check-doc-links.sh [file.md ...] (default: all *.md
# and *.MD under docs/). Skips http(s) and pure #anchors. Exits 1 if
# any link target is missing, so it can gate CI.
set -u
cd "$(dirname "$0")/.."

files="$*"
if [ -z "$files" ]; then
    files=$(find docs -name "*.md" -o -name "*.MD")
fi

out=$(mktemp)
for file in $files; do
    dir=$(dirname "$file")
    # Markdown links/images: ](target); raw HTML: src="target".
    grep -oE '\]\(([^)]+)\)|src="([^"]+)"' "$file" | while read -r match; do
        target=$(echo "$match" | sed -e 's/^](\(.*\))$/\1/' -e 's/^src="\(.*\)"$/\1/' -e 's/ .*//' -e 's/#.*//')
        case "$target" in
            ""|http*|mailto:*|res://*|user://*) continue ;;
        esac
        if [ ! -e "$dir/$target" ]; then
            echo "dead link: $file -> $target"
        fi
    done
done > "$out"

cat "$out"
if [ -s "$out" ]; then
    rm -f "$out"
    exit 1
fi
rm -f "$out"

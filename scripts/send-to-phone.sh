#!/bin/sh
# Send a file to a LocalSend device on the LAN (protocol v2, port
# 53317). With no IP argument the local /24 is scanned for a device
# whose /info alias matches LOCALSEND_ALIAS (default: any responder).
#
#   ./scripts/send-to-phone.sh [file] [ip]
#
# The phone must have LocalSend open; it asks to accept the transfer
# unless Quick Save is on. Encryption on the phone side must be https
# (the default) or http - both are tried.
set -u
cd "$(dirname "$0")/.."

FILE="${1:-godot/solitaire_godot3/dist/klondike-debug.apk}"
PHONE_IP="${2:-}"
PORT=53317
ALIAS="${LOCALSEND_ALIAS:-}"

[ -f "$FILE" ] || { echo "error: no such file: $FILE" >&2; exit 1; }
SIZE=$(wc -c < "$FILE" | tr -d ' ')
NAME=$(basename "$FILE")

# curl against both LocalSend protocols; https is the app default.
info() { # ip -> device info json on stdout, or nothing
    for scheme in https http; do
        out=$(curl -sk --connect-timeout 1 --max-time 2 \
            "$scheme://$1:$PORT/api/localsend/v2/info" 2>/dev/null)
        if printf '%s' "$out" | grep -q '"alias"'; then
            printf '%s %s\n' "$scheme" "$out"
            return 0
        fi
    done
    return 1
}

if [ -z "$PHONE_IP" ]; then
    # Every private /24 this host sits on (LAN, plus Tailscale and the
    # VirtualBox/VMware/WSL adapters); 169.254 link-local is skipped.
    SUBNETS=$(ipconfig | grep -o 'IPv4 Address[^:]*: [0-9.]*' \
        | grep -o '[0-9.]*' | cut -d. -f1-3 \
        | grep -v '^169\.254' | sort -u)
    [ -n "$SUBNETS" ] || { echo "error: could not determine local subnets" >&2; exit 1; }
    echo "scanning for LocalSend on :$PORT over: $(echo $SUBNETS | tr '\n' ' ')"
    PHONE_IP=$(
        for SUBNET in $SUBNETS; do
            seq 1 254 | xargs -P 64 -I{} sh -c '
                for scheme in https http; do
                    out=$(curl -sk --connect-timeout 1 --max-time 2 \
                        "$scheme://'"$SUBNET"'.{}:'"$PORT"'/api/localsend/v2/info" 2>/dev/null)
                    case "$out" in *\"alias\"*) echo "'"$SUBNET"'.{}"; break ;; esac
                done
            '
        done | head -1
    )
    [ -n "$PHONE_IP" ] || { echo "error: no LocalSend device found (is the app open on the phone?)" >&2; exit 1; }
fi

LINE=$(info "$PHONE_IP") || { echo "error: no LocalSend responding at $PHONE_IP" >&2; exit 1; }
SCHEME=$(printf '%s' "$LINE" | cut -d' ' -f1)
JSON=$(printf '%s' "$LINE" | cut -d' ' -f2-)
DEVICE=$(printf '%s' "$JSON" | grep -o '"alias": *"[^"]*"' | sed 's/.*: *"//; s/"//')
echo "found LocalSend device: ${DEVICE:-unknown} at $PHONE_IP ($SCHEME)"
if [ -n "$ALIAS" ] && [ "$DEVICE" != "$ALIAS" ]; then
    echo "error: alias mismatch - wanted '$ALIAS'" >&2; exit 1
fi

FINGERPRINT=$(cat /proc/sys/kernel/random/uuid 2>/dev/null || date +%s%N)
PREP=$(curl -sk --max-time 15 \
    -X POST "$SCHEME://$PHONE_IP:$PORT/api/localsend/v2/prepare-upload" \
    -H 'Content-Type: application/json' \
    -d '{
      "info": {
        "alias": "devin-cli",
        "version": "2.1",
        "deviceModel": "cli",
        "deviceType": "desktop",
        "fingerprint": "'"$FINGERPRINT"'",
        "port": '"$PORT"',
        "protocol": "'"$SCHEME"'",
        "download": true
      },
      "files": {
        "apk": {
          "id": "apk",
          "fileName": "'"$NAME"'",
          "size": '"$SIZE"',
          "fileType": "application/vnd.android.package-archive"
        }
      }
    }')
printf '%s' "$PREP" | grep -q '"sessionId"' || {
    echo "error: prepare-upload declined: $PREP" >&2; exit 1
}
SESSION=$(printf '%s' "$PREP" | grep -o '"sessionId": *"[^"]*"' | sed 's/.*: *"//; s/"//')
TOKEN=$(printf '%s' "$PREP" | grep -o '"apk": *"[^"]*"' | sed 's/.*: *"//; s/"//')
[ -n "$SESSION" ] && [ -n "$TOKEN" ] || { echo "error: bad prepare response: $PREP" >&2; exit 1; }

echo "sending $NAME ($SIZE bytes) ..."
curl -sk --max-time 300 \
    -X POST "$SCHEME://$PHONE_IP:$PORT/api/localsend/v2/upload?sessionId=$SESSION&fileId=apk&token=$TOKEN" \
    -H 'Content-Type: application/octet-stream' \
    --data-binary "@$FILE" && echo && echo "done - accept the transfer on the phone if prompted"

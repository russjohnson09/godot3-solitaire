#!/usr/bin/env bash
# Generates the Android release keystore used by the "Android" export preset.
#
# Output: <repo>/keystores/release.keystore - gitignored, never commit it.
# The keystore lives OUTSIDE godot/ on purpose: anything inside the project
# dir can be bundled into exported .pck/APK files.
#
# Policy: one key per project. Sharing a single key across apps works —
# identity is package+key, so any key can sign any app — but a dedicated
# key contains a leak to one app and lets this project be handed off
# without handing over the signing identity of other apps.
#
# Usage:
#   ./rust/tools/create-release-keystore.sh          (prompts for alias/password)
#   RELEASE_KEY_ALIAS=mykey RELEASE_KEY_PASSWORD=secret \
#       ./rust/tools/create-release-keystore.sh      (non-interactive)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
KEYSTORE_DIR="$REPO_ROOT/keystores"
KEYSTORE="$KEYSTORE_DIR/release.keystore"

find_keytool() {
    if command -v keytool >/dev/null 2>&1; then
        command -v keytool
        return
    fi
    local candidates=(
        "${JAVA_HOME:+$JAVA_HOME/bin/keytool}"
        "/c/Program Files/Eclipse Adoptium/jdk-21.0.8.9-hotspot/bin/keytool"
        "/c/Program Files/Android/Android Studio/jbr/bin/keytool"
    )
    local c
    for c in "${candidates[@]}"; do
        [ -z "$c" ] && continue
        [ -f "$c.exe" ] && { echo "$c.exe"; return; }
        [ -f "$c" ] && { echo "$c"; return; }
    done
    return 1
}

KEYTOOL="$(find_keytool)" || {
    echo "error: keytool not found. Install a JDK or add keytool to PATH." >&2
    exit 1
}

if [ -f "$KEYSTORE" ]; then
    echo "error: $KEYSTORE already exists - refusing to overwrite" >&2
    exit 1
fi

ALIAS="${RELEASE_KEY_ALIAS:-}"
PASSWORD="${RELEASE_KEY_PASSWORD:-}"
DNAME="${RELEASE_KEY_DNAME:-CN=klondike-solitaire}"

if [ -z "$ALIAS" ]; then
    read -rp "Key alias [release]: " ALIAS
    ALIAS="${ALIAS:-release}"
fi
if [ -z "$PASSWORD" ]; then
    read -rsp "Keystore password: " PASSWORD; echo
    read -rsp "Confirm password:  " CONFIRM; echo
    [ "$PASSWORD" = "$CONFIRM" ] || { echo "error: passwords do not match" >&2; exit 1; }
fi
if [ "${#PASSWORD}" -lt 6 ]; then
    echo "error: keytool requires a password of at least 6 characters" >&2
    exit 1
fi

mkdir -p "$KEYSTORE_DIR"

# keytool is a Windows binary - it needs a Windows-style path, not /d/dev/...
KEYSTORE_WIN="$(cygpath -w "$KEYSTORE" 2>/dev/null || echo "$KEYSTORE")"

"$KEYTOOL" -genkeypair -v \
    -keystore "$KEYSTORE_WIN" \
    -alias "$ALIAS" \
    -keyalg RSA -keysize 2048 \
    -validity 10000 \
    -storepass "$PASSWORD" -keypass "$PASSWORD" \
    -dname "$DNAME"

cat <<EOF

Created: $KEYSTORE

The preset points at keystores/release.keystore via a relative path
(../../keystores/release.keystore from godot/solitaire_godot3/), so
set in export_presets.cfg or the editor's Android preset:
  Release Keystore: ../../keystores/release.keystore
  Release User:     $ALIAS
  Release Password: (the password you entered)

Back up the keystore AND its password somewhere safe — losing either
means you can never update the installed app again.
EOF

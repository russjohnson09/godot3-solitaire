#!/bin/sh
# Pointer: the real script lives in rust/tools/ next to the other repo
# tooling; this wrapper keeps the documented scripts/ path working.
exec "$(dirname "$0")/../rust/tools/create-release-keystore.sh" "$@"

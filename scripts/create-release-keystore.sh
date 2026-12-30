#!/bin/sh
# Pointer: repo tooling lives in rust/tools/ as Rust bins (scripts
# default to Rust - see AGENTS.md); this wrapper just runs the tool.
TOOLS_MANIFEST="$(cd "$(dirname "$0")/../rust/tools" && pwd)/Cargo.toml"
exec cargo run --quiet --release --manifest-path "$TOOLS_MANIFEST" \
    --bin create-release-keystore "$@"

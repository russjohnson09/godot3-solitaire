#!/bin/sh
# Reproduce the CI visual-diff capture locally: the PNGs land in the
# committed baseline dirs (screenshots/{klondike,phone,gamehat}/) and
# are byte-identical to what visual.yml produces, because they come
# out of the same pinned image (llvmpipe + pinned FreeType). Use this
# to regenerate baselines before pushing a deliberate UI change.
#
# Mirrors the visual.yml steps exactly:
#   1. Build the GDNative .so for Linux (the image ships no Rust
#      toolchain; the lib rides in on the /work mount).
#   2. Pull the GHCR image main publishes; fall back to a local build
#      of Dockerfile.visual when it is missing (or VISUAL_BUILD_IMAGE=1).
#   3. docker run the image - its ENTRYPOINT is capture-screenshots.sh.
#
# For a quick layout check that does NOT touch the baselines, run
# scripts/capture-screenshots.sh --local natively instead.
set -eu

# Git Bash path conversion would rewrite container paths like /work.
export MSYS_NO_PATHCONV=1

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
# Docker Desktop wants a Windows-style mount source (D:/...) - pwd -W
# gives one under MSYS; on POSIX it just echoes the path back.
ROOT_HOST="$(cd "$ROOT" && (pwd -W 2>/dev/null || pwd))"
IMAGE="${VISUAL_IMAGE:-ghcr.io/russjohnson09/godot3-solitaire/visual:latest}"

# 1. The .so must be a Linux build no matter what the host is. On a
#    Linux host with cargo, build natively (same as the CI runner);
#    otherwise use a throwaway rust container. The vendored
#    gdnative-sys needs libclang for bindgen - installed per run,
#    which is cheap next to the image pull. CARGO_TARGET_DIR keeps
#    the Linux artifacts out of the host's target/debug.
if [ "$(uname -s)" = "Linux" ] && command -v cargo >/dev/null 2>&1; then
    NO_DEFAULT_FEATURES=1 sh "$ROOT/godot/solitaire_godot3/build.sh"
else
    docker run --rm \
        -v "$ROOT_HOST:/work" -w /work/godot/solitaire_godot3 \
        -v solitaire-cargo-registry:/usr/local/cargo/registry \
        -e NO_DEFAULT_FEATURES=1 \
        -e CARGO_TARGET_DIR=/work/godot/solitaire_godot3/rust/target/linux-docker \
        rust:1-bookworm \
        sh -c 'apt-get update -qq &&
               apt-get install -y -qq --no-install-recommends clang libclang-dev &&
               (cd rust && cargo build --no-default-features) &&
               cp rust/target/linux-docker/debug/libsolitaire_godot3.so bin/'
fi

# 2. Same image the PR job uses; build it ourselves when GHCR has no
#    copy yet or when asked to test a Dockerfile.visual edit.
if [ "${VISUAL_BUILD_IMAGE:-0}" = "1" ] || ! docker pull "$IMAGE"; then
    docker build -f "$ROOT/Dockerfile.visual" -t "$IMAGE" "$ROOT"
fi

# 3. Identical to visual.yml's capture step.
docker run --rm -v "$ROOT_HOST:/work" "$IMAGE"

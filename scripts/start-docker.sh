#!/bin/sh
# Start Docker Desktop (Windows) and wait for the engine to answer.
# No-op when the engine is already up.
#
#   ./scripts/start-docker.sh
#
# Override the install path with DOCKER_DESKTOP_EXE if Docker
# Desktop lives somewhere else.
set -eu

if docker version >/dev/null 2>&1; then
    echo "docker engine already running"
    exit 0
fi

exe="${DOCKER_DESKTOP_EXE:-/c/Program Files/Docker/Docker/Docker Desktop.exe}"
if [ ! -f "$exe" ]; then
    echo "error: Docker Desktop not found at $exe" >&2
    echo "set DOCKER_DESKTOP_EXE to its path" >&2
    exit 1
fi

echo "starting Docker Desktop..."
("$exe" >/dev/null 2>&1 &)

# The engine takes a while (VM boot + image store init).
for i in $(seq 1 60); do
    if docker version >/dev/null 2>&1; then
        echo "docker engine up: $(docker version --format '{{.Server.Version}}')"
        exit 0
    fi
    sleep 3
done

echo "error: docker engine did not come up within 3 minutes" >&2
exit 1

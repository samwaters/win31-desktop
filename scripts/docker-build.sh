#!/bin/sh
# Builds the project in the win31de-dev container (docker/Dockerfile), for
# machines without Qt 6. The build tree is build-docker/.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
docker image inspect win31de-dev >/dev/null 2>&1 \
    || docker build -t win31de-dev -f "$root/docker/Dockerfile" "$root/docker"
docker run --rm -e LANG=C.UTF-8 -v "$root":/src -w /src win31de-dev sh -c \
    'cmake -S . -B build-docker -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo >/dev/null && cmake --build build-docker'

#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 HI-REST and the HFIM contributors
# SPDX-License-Identifier: MIT
# Build the runtime image hfim-sim-qemu-xuantie:<version> and register the
# package so hfim-core can find it (hfim doctor and resolve_simulator() read
# ~/.hfim/simulators/, never the image tag).
#
# The image is linux/amd64 on every host. XuanTie publishes its compiler for
# x86-64 only, so an arm64 image could not compile a benchmark; on an Apple
# Silicon Mac Docker runs the amd64 image emulated, and the Mac builds the
# same ELF as an x86-64 machine. The platform goes on the build, not on the
# Dockerfile's FROM lines: an image built for amd64 on an arm64 host from a
# pinned FROM is indexed as arm64, and `docker run --platform linux/amd64`
# then does not find it. hfim-core runs the image without --platform.
#
# --dry-run prints the build and the registration, and runs neither.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
VERSION=$(grep -E '^version:' "$ROOT/manifest.yaml" | awk '{print $2}')
PLATFORM=linux/amd64
# shellcheck disable=SC2206  # DOCKER_BUILD_ARGS is a list of arguments
BUILD=(docker build --platform "$PLATFORM" ${DOCKER_BUILD_ARGS:-}
       -t "hfim-sim-qemu-xuantie:$VERSION" -t hfim-sim-qemu-xuantie:latest "$ROOT")
REGISTRY="${HFIM_HOME:-$HOME/.hfim}/simulators/hfim-sim-qemu-xuantie/$VERSION"

if [ "${1:-}" = "--dry-run" ]; then
    echo "would run: ${BUILD[*]}"
    echo "would register hfim-sim-qemu-xuantie@$VERSION at $REGISTRY"
    exit 0
fi

"${BUILD[@]}"
echo "built hfim-sim-qemu-xuantie:$VERSION ($PLATFORM)"

mkdir -p "$REGISTRY"
cp "$ROOT/manifest.yaml" "$REGISTRY/manifest.yaml"
echo "registered hfim-sim-qemu-xuantie@$VERSION at $REGISTRY"

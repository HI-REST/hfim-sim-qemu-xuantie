#!/usr/bin/env bash
# Build the runtime image hfim-sim-qemu-xuantie:<version> and register the
# package so hfim-core can find it (hfim doctor and resolve_simulator() read
# ~/.hfim/simulators/, never the image tag).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
VERSION=$(grep -E '^version:' "$ROOT/manifest.yaml" | awk '{print $2}')
docker build ${DOCKER_BUILD_ARGS:-} -t "hfim-sim-qemu-xuantie:$VERSION" -t hfim-sim-qemu-xuantie:latest "$ROOT"
echo "built hfim-sim-qemu-xuantie:$VERSION"

REGISTRY="${HFIM_HOME:-$HOME/.hfim}/simulators/hfim-sim-qemu-xuantie/$VERSION"
mkdir -p "$REGISTRY"
cp "$ROOT/manifest.yaml" "$REGISTRY/manifest.yaml"
echo "registered hfim-sim-qemu-xuantie@$VERSION at $REGISTRY"

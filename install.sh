#!/usr/bin/env bash
# Native install: build the XUANTIE-RV QEMU fork with plugins into a prefix
# and the icount plugin against it. Requires QEMU's build dependencies (see
# the Dockerfile's first stage for the Debian package list).
#
# Usage: HFIM_SIM_QEMU_XUANTIE=/opt/hfim-sim-qemu-xuantie ./install.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
PREFIX="${HFIM_SIM_QEMU_XUANTIE:-/opt/hfim-sim-qemu-xuantie}"
VERSION=$(grep -E '^version:' "$ROOT/manifest.yaml" | awk '{print $2}')
BRANCH="${XUANTIE_QEMU_BRANCH:-xuantie-qemu-9.0}"
SRC="${QEMU_SRC:-$ROOT/build/qemu}"
if [ ! -d "$SRC" ]; then
    git clone --depth 1 --branch "$BRANCH" https://github.com/XUANTIE-RV/qemu.git "$SRC"
fi
cd "$SRC"
./configure --target-list=riscv64-softmmu \
    --enable-plugins --enable-dynsoc --disable-docs --disable-gtk --disable-sdl \
    --disable-opengl --disable-virglrenderer --disable-vnc --disable-spice \
    --disable-curses --disable-xen --disable-kvm --prefix="$PREFIX"
ninja -C build -j"$(nproc)" && ninja -C build install
make -C "$ROOT/plugins" QEMU_BUILD_DIR="$SRC/build" CC=gcc
mkdir -p "$PREFIX/lib" && cp "$ROOT/plugins/libicount_breakpoint.so" "$PREFIX/lib/"
cp "$ROOT/manifest.yaml" "$PREFIX/manifest.yaml"

REGISTRY="${HFIM_HOME:-$HOME/.hfim}/simulators/hfim-sim-qemu-xuantie/$VERSION"
mkdir -p "$REGISTRY"
cp "$ROOT/manifest.yaml" "$REGISTRY/manifest.yaml"

echo "hfim-sim-qemu-xuantie $VERSION installed under $PREFIX; export HFIM_SIM_QEMU_XUANTIE=$PREFIX"
echo "registered at $REGISTRY"

#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 HI-REST and the HFIM contributors
# SPDX-License-Identifier: MIT
# Native install: build the XUANTIE-RV QEMU fork with plugins into a prefix,
# the icount plugin against that QEMU's own header, and XuanTie's bare-metal
# toolchain beside it. Requires QEMU's build dependencies (see the
# Dockerfile's first stage for the Debian package list) and an x86-64 host
# (XuanTie publishes the toolchain for x86-64 Linux only).
#
# The same QEMU commit and the same toolchain archive as the image: a native
# Server and a docker Member run one simulator.
#
# Usage: HFIM_SIM_QEMU_XUANTIE=/opt/hfim-sim-qemu-xuantie ./install.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
PREFIX="${HFIM_SIM_QEMU_XUANTIE:-/opt/hfim-sim-qemu-xuantie}"
VERSION=$(grep -E '^version:' "$ROOT/manifest.yaml" | awk '{print $2}')
COMMIT="${XUANTIE_QEMU_COMMIT:-3287d345c7f5d60d5c8774d90752f5f710744f85}"
TOOLCHAIN_URL="${XUANTIE_TOOLCHAIN_URL:-https://occ-oss-prod.oss-cn-hangzhou.aliyuncs.com/resource//1732862099878/Xuantie-900-gcc-elf-newlib-x86_64-V3.0.1-20241120.tar.gz}"
TOOLCHAIN_SHA256="${XUANTIE_TOOLCHAIN_SHA256:-7f41b3c1b70b179d54e28e129531746f5e329989868d4c8325b0931c7cb77410}"
SRC="${QEMU_SRC:-$ROOT/build/qemu}"

if [ "$(uname -m)" != "x86_64" ]; then
    echo "hfim-sim-qemu-xuantie: XuanTie's toolchain runs on x86-64 Linux only;" \
         "this host is $(uname -m). Use the docker form instead." >&2
    exit 1
fi

# The fork's xuantie-qemu-9.0 branch at a fixed commit, as the image: the
# branch moves, and its head would be another QEMU under the same version.
if [ ! -d "$SRC/.git" ]; then
    git init -q "$SRC"
    git -C "$SRC" remote add origin https://github.com/XUANTIE-RV/qemu.git
    git -C "$SRC" fetch -q --depth 1 origin "$COMMIT"
    git -C "$SRC" checkout -q FETCH_HEAD
fi
have=$(git -C "$SRC" rev-parse HEAD)
if [ "$have" != "$COMMIT" ]; then
    echo "hfim-sim-qemu-xuantie: $SRC is at $have, not $COMMIT; remove it to fetch" \
         "the pinned commit" >&2
    exit 1
fi
cd "$SRC"
./configure --target-list=riscv64-softmmu \
    --enable-plugins --enable-dynsoc --disable-docs --disable-gtk --disable-sdl \
    --disable-opengl --disable-virglrenderer --disable-vnc --disable-spice \
    --disable-curses --disable-xen --disable-kvm --prefix="$PREFIX"
ninja -C build -j"$(nproc)" && ninja -C build install

# The plugin against the header this QEMU installed. The Makefile's default
# include path is a qemu-bundle path that a --prefix build does not have, so
# the compiler took the first qemu-plugin.h it found elsewhere: a newer
# QEMU's, whose plugin API this fork refuses ("requires API version 4, but
# this QEMU supports only up to version 2").
make -C "$ROOT/plugins" clean >/dev/null
make -C "$ROOT/plugins" QEMU_BUILD_DIR="$SRC/build" QEMU_CFLAGS="-I$PREFIX/include" CC=gcc
mkdir -p "$PREFIX/lib" && cp "$ROOT/plugins/libicount_breakpoint.so" "$PREFIX/lib/"
refused=$(timeout 5 "$PREFIX/bin/qemu-system-riscv64" -machine none -display none -S \
    -plugin "$PREFIX/lib/libicount_breakpoint.so,output=/dev/null" 2>&1 \
    | grep "Could not load plugin" || true)
if [ -n "$refused" ]; then
    echo "hfim-sim-qemu-xuantie: the plugin does not load: $refused" >&2
    exit 1
fi

# XuanTie's bare-metal toolchain, pinned by content, its commands in
# $PREFIX/bin where hfim-core looks for the package's compiler.
if [ ! -x "$PREFIX/toolchain/bin/riscv64-unknown-elf-gcc" ]; then
    tmp=$(mktemp -d)
    curl -fL "$TOOLCHAIN_URL" -o "$tmp/toolchain.tar.gz"
    echo "$TOOLCHAIN_SHA256  $tmp/toolchain.tar.gz" | sha256sum -c -
    mkdir -p "$PREFIX/toolchain"
    tar -xzf "$tmp/toolchain.tar.gz" -C "$PREFIX/toolchain" --strip-components=1
    rm -rf "$tmp"
fi
for tool in "$PREFIX/toolchain/bin/"riscv64-unknown-elf-*; do
    ln -sf "$tool" "$PREFIX/bin/$(basename "$tool")"
done

cp "$ROOT/manifest.yaml" "$PREFIX/manifest.yaml"

REGISTRY="${HFIM_HOME:-$HOME/.hfim}/simulators/hfim-sim-qemu-xuantie/$VERSION"
mkdir -p "$REGISTRY"
cp "$ROOT/manifest.yaml" "$REGISTRY/manifest.yaml"

echo "hfim-sim-qemu-xuantie $VERSION installed under $PREFIX; export HFIM_SIM_QEMU_XUANTIE=$PREFIX"
echo "registered at $REGISTRY"

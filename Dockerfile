# hfim-sim-qemu-xuantie runtime image: the XUANTIE-RV QEMU fork (riscv64
# softmmu) with real C906 CPU models, the FIM icount breakpoint plugin,
# gdb-multiarch and the Xuantie glibc-linux cross toolchain.
#
# Recipe confirmed live against the actual server build (<user>@, 2026-09):
#   git remote:  git@github.com:XUANTIE-RV/qemu.git
#   branch:      xuantie-qemu-9.0
#   configure:   --target-list=riscv64-softmmu,riscv64-linux-user
#                --enable-debug --enable-dynsoc
#   cpu models present (qemu-system-riscv64 -cpu help): c906, c906fd,
#     c906fdv, thead-c906 - c906fdv is what qemu_controller.py's own
#     default was written against, and vanilla upstream QEMU has never
#     carried it (its closest match, thead-c906, is a different, less
#     precise model - see hfim-sim-qemu's README for that distinction).

# ---- Stage 1: XuanTie QEMU from source -------------------------------
FROM debian:bookworm-slim AS qemu-builder
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential ninja-build meson pkg-config python3 python3-venv \
        libglib2.0-dev libpixman-1-dev libslirp-dev zlib1g-dev \
        git ca-certificates \
    && rm -rf /var/lib/apt/lists/*
ARG XUANTIE_QEMU_BRANCH=xuantie-qemu-9.0
RUN git clone --depth 1 --branch ${XUANTIE_QEMU_BRANCH} \
        https://github.com/XUANTIE-RV/qemu.git /tmp/qemu
WORKDIR /tmp/qemu
RUN ./configure \
        --target-list=riscv64-softmmu \
        --enable-plugins --enable-dynsoc --disable-docs \
        --disable-gtk --disable-sdl --disable-opengl --disable-virglrenderer \
        --disable-vnc --disable-spice --disable-curses \
        --disable-xen --disable-kvm \
        --prefix=/opt/qemu \
    && ninja -C build -j"$(nproc)" \
    && ninja -C build install
# riscv64-linux-user (the server also builds qemu-riscv64) is dropped here:
# hfim-core only ever launches the softmmu binary (-kernel/-bios none, the
# same bare-metal launch shape every other hfim-sim-* package uses), so
# carrying the user-mode binary would just be dead weight in the image.
# --enable-debug is dropped too: it's a slower, assert-heavy build the
# server happens to run for its own development; this package tracks the
# same source and CPU models without that overhead.

# ---- Stage 2: the icount plugin against that QEMU ---------------------
FROM qemu-builder AS plugin-builder
COPY plugins/ /tmp/plugins/
WORKDIR /tmp/plugins
RUN HEADER_DIR=$( \
        if [ -f /tmp/qemu/build/qemu-bundle/usr/local/include/qemu-plugin.h ]; then \
            echo /tmp/qemu/build; \
        elif [ -f /opt/qemu/include/qemu-plugin.h ]; then \
            echo /opt/qemu; \
        else \
            find /tmp/qemu/build -name qemu-plugin.h -printf '%h\n' -quit 2>/dev/null | head -1; \
        fi \
    ) && echo "Using QEMU headers from: $HEADER_DIR" \
    && make \
        QEMU_BUILD_DIR="$HEADER_DIR" \
        QEMU_CFLAGS="-I$HEADER_DIR/qemu-bundle/usr/local/include -I$HEADER_DIR/include -I/opt/qemu/include" \
        CC=gcc \
    && mkdir -p /opt/qemu/lib && cp libicount_breakpoint.so /opt/qemu/lib/

# ---- Stage 3: runtime ---------------------------------------------------
FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
        libglib2.0-0 libpixman-1-0 libslirp0 zlib1g \
        gdb-multiarch \
        curl xz-utils \
        make cmake python3 \
    && rm -rf /var/lib/apt/lists/*
# Xuantie's own glibc-linux cross toolchain, NOT gcc-riscv64-unknown-elf
# from apt (that's a bare-metal toolchain; this fork's own vendor build
# only ships a linux-gnu one - confirmed hfim-sdk's -nostdlib/-ffreestanding
# bare-metal build path still works against it, see README.md).
ARG XUANTIE_TOOLCHAIN_URL=https://github.com/XUANTIE-RV/xuantie-gnu-toolchain/releases/download/V3.0.1/Xuantie-900-gcc-linux-6.6.0-glibc-x86_64-V3.0.1-20241120.tar.gz
RUN mkdir -p /opt/toolchain && \
    curl -fL "$XUANTIE_TOOLCHAIN_URL" -o /tmp/toolchain.tar.gz && \
    tar -xzf /tmp/toolchain.tar.gz -C /opt/toolchain --strip-components=1 && \
    rm /tmp/toolchain.tar.gz
ENV PATH="/opt/toolchain/bin:${PATH}"
COPY --from=plugin-builder /opt/qemu /opt/qemu
COPY manifest.yaml /opt/qemu/manifest.yaml
ENV PATH="/opt/qemu/bin:${PATH}"
LABEL org.hfim.simulator=hfim-sim-qemu-xuantie

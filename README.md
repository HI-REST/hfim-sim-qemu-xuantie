# hfim-sim-qemu-xuantie

The XUANTIE-RV QEMU fork (`github.com/XUANTIE-RV/qemu`, branch
`xuantie-qemu-9.0`) packaged for HFIM: riscv64 softmmu built with plugins,
the FIM icount plugin (`plugins/`) built against it, gdb-multiarch, the
Xuantie cross toolchain, and a `manifest.yaml` that tells hfim how to
use it.

- laptop: `./build.sh` produces `hfim-sim-qemu-xuantie:<version>`, a
  `linux/amd64` image on every host (`./build.sh --dry-run` prints the
  build); run campaigns with `HFIM_RUNTIME=docker`. On an Apple Silicon Mac
  Docker runs it emulated, so the Mac compiles with XuanTie's own compiler
  and builds the same ELF as an x86-64 machine, only slower.
- server: `HFIM_SIM_QEMU_XUANTIE=/opt/hfim-sim-qemu-xuantie ./install.sh`
  builds into a prefix (x86-64 only); run with `HFIM_RUNTIME=native`. It
  builds the same QEMU commit as the image, the plugin against that QEMU's
  own header (it refuses if the QEMU will not load it), and puts the same
  toolchain archive under `toolchain/`, its commands in `bin/`.

## 9.0.4

For multi-hart PC-hit stops, the plugin briefly holds competing harts
near the requested hit. This reduces late stops. Clients that check the
stop witness still reject any detected overshoot. Single-hart execution
is unchanged.

## Why a second QEMU package

The fork carries T-Head's C906 CPU models (`c906`, `c906fd`, `c906fdv`),
which upstream QEMU has never had; upstream's closest is the generic
`thead-c906`. Boards built on the C906 (the Nezha D1, template
`hfim-template-nezha-c906-qemu`) need this package. Everything else uses
`hfim-sim-qemu`, the upstream build: the PolarFire SoC machine
(`microchip-icicle-kit`), for one, is the same in upstream QEMU.

## Toolchain

The image, and a native install since 9.0.1, carry Xuantie's bare-metal
toolchain, elf-newlib V3.0.1 (`riscv64-unknown-elf-gcc`). It runs on x86-64
only, which is why the image is `linux/amd64` everywhere since 9.0.2, and
why the manifest says `compilers: bundled` for the native form: a Server
needs no compiler of its own for this package. Xuantie publishes its
toolchains on its OCC download centre (www.xrvm.cn/community/download), not
on GitHub; the Dockerfile pins the archive's URL and sha256. It also ships
newlib's `crt0.o`, which hfim-sdk's newlib runtime needs.

## Plugin

`plugins/` is a copy of hfim-sim-qemu's `plugins/`, kept identical; it is
built here only because the plugin API is per QEMU build. Change it in
hfim-sim-qemu and copy it over. See `plugins/README.md` for its arguments.

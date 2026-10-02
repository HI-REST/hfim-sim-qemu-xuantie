# hfim-sim-qemu-xuantie

The XUANTIE-RV QEMU fork (`github.com/XUANTIE-RV/qemu`, branch
`xuantie-qemu-9.0`) packaged for HFIM: riscv64 softmmu built with plugins,
the FIM icount plugin (`plugins/`) built against it, gdb-multiarch, the
Xuantie cross toolchain, and a `manifest.yaml` that tells hfim-core how to
use it.

- laptop: `./build.sh` produces `hfim-sim-qemu-xuantie:<version>`; run
  campaigns with `HFIM_RUNTIME=docker`.
- server: `HFIM_SIM_QEMU_XUANTIE=/opt/hfim-sim-qemu-xuantie ./install.sh`
  builds into a prefix; run with `HFIM_RUNTIME=native`.

## Why a second QEMU package

The fork carries T-Head's C906 CPU models (`c906`, `c906fd`, `c906fdv`),
which upstream QEMU has never had; upstream's closest is the generic
`thead-c906`. Boards built on the C906 (the Nezha D1, template
`hfim-template-nezha-c906`) need this package. Everything else uses
`hfim-sim-qemu`, the upstream build: the PolarFire SoC machine
(`microchip-icicle-kit`), for one, is the same in upstream QEMU.

## Toolchain

Xuantie ships only a glibc-linux cross toolchain
(`riscv64-unknown-linux-gnu-gcc`), not a bare-metal `-elf` one. hfim-sdk's
`-nostdlib -ffreestanding` build still produces a bare-metal ELF with it,
which is what the `qemu-bare` SDK target expects.

## Plugin

`plugins/` is a copy of hfim-sim-qemu's `plugins/`, kept identical; it is
built here only because the plugin API is per QEMU build. Change it in
hfim-sim-qemu and copy it over. See `plugins/README.md` for its arguments.

# Part 8 Labs

Starter materials for kernel build, boot, trace, and patch labs. The Linux kernel source is **not** vendored in this repository — clone locally and set `KERNEL_SRC`.

## Setup

```bash
export KERNEL_SRC="$HOME/src/linux"
./scripts/verify-part-08.sh
```

Or run the lab script directly:

```bash
./labs/part-08/scripts/setup-kernel-build.sh
```

## Directory Layout

| Path | Purpose |
|------|---------|
| [configs/learn-c-base.config](configs/learn-c-base.config) | Kconfig fragment (debug, ftrace) |
| [scripts/setup-kernel-build.sh](scripts/setup-kernel-build.sh) | Toolchain verification |
| [scripts/qemu-boot-test.sh.template](scripts/qemu-boot-test.sh.template) | VM boot template |
| `m8.N-*/` | One folder per module, holding its worksheet |
| [checklists/](checklists/) | VM safety and kernel patch review |

## Worksheets

| Worksheet | Module |
|-----------|--------|
| [m8.1-kernel-architecture/8.1-boot-log-analysis.md](m8.1-kernel-architecture/8.1-boot-log-analysis.md) | 8.1 |
| [m8.2-kernel-build/8.2-kbuild-tour.md](m8.2-kernel-build/8.2-kbuild-tour.md) | 8.2 |
| [m8.3-subsystems-apis/8.3-coding-style-lab.md](m8.3-subsystems-apis/8.3-coding-style-lab.md) | 8.3 |
| [m8.4-mm-scheduling/8.4-mm-sched-kernel-tour.md](m8.4-mm-scheduling/8.4-mm-sched-kernel-tour.md) | 8.4 |
| [m8.5-synchronization/8.5-locking-scavenger-hunt.md](m8.5-synchronization/8.5-locking-scavenger-hunt.md) | 8.5 |

## Disk and RAM

- ~25 GB free for tree + build directory
- 8 GB RAM minimum; 16 GB recommended for `make -j$(nproc)`

## Safety

Read [checklists/vm-safety-checklist.md](checklists/vm-safety-checklist.md) before booting a custom kernel.

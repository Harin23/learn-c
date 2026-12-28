# Part 9 Labs

Out-of-tree kernel module starters and worksheets. Kernel source is **not** vendored — set `KERNEL_SRC` to your Part 8 tree.

## Setup

```bash
export KERNEL_SRC="$HOME/src/linux"
./scripts/verify-part-09.sh
```

Before Module 9.1, merge [configs/learn-c-modules.config](configs/learn-c-modules.config) into your Part 8 kernel config and rebuild the VM kernel.

## Build Pattern

From any starter directory:

```bash
export KERNEL_SRC="$HOME/src/linux"
make
```

Produces `.ko` in the same directory. Copy to VM and `sudo insmod module.ko`.

## Directory Layout

| Path | Purpose |
|------|---------|
| [configs/learn-c-modules.config](configs/learn-c-modules.config) | CONFIG_MODULES fragment |
| [m9.1-loadable-modules/lab3-hello-lkm/](m9.1-loadable-modules/lab3-hello-lkm/) | Basic LKM starter |
| [m9.2-character-devices/lab3-chardev-buffer/](m9.2-character-devices/lab3-chardev-buffer/) | Circular buffer char device |
| [m9.3-sysfs-procfs/lab3-sysfs-stats/](m9.3-sysfs-procfs/lab3-sysfs-stats/) | Char dev + sysfs stats skeleton |
| [m9.4-pci-drivers/lab3-pci-skeleton/](m9.4-pci-drivers/lab3-pci-skeleton/) | PCI driver registration skeleton |
| [m9.2-character-devices/user-tools/](m9.2-character-devices/user-tools/) | User-space test programs |
| `m9.N-*/` | One folder per module: worksheet and starter code |
| [checklists/](checklists/) | VM safety and LKM review |

## User-Space Test Tools

```bash
gcc -Wall -Wextra -std=c11 -o test_read m9.2-character-devices/user-tools/test_read.c
gcc -Wall -Wextra -std=c11 -o test_write m9.2-character-devices/user-tools/test_write.c
```

## Safety

Read [checklists/module-vm-safety-checklist.md](checklists/module-vm-safety-checklist.md) before `insmod`.

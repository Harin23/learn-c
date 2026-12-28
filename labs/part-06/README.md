# Part 6 Labs

Architecture and OS labs — mix of C programs, shell observation, and written analysis.

| Lab | File | Module |
|-----|------|--------|
| Hello / assembly source | [m6.1-cpu-architecture/lab1-assembly/hello.c](m6.1-cpu-architecture/lab1-assembly/hello.c), [m6.1-cpu-architecture/lab3-gdb-disassemble/add_regs.c](m6.1-cpu-architecture/lab3-gdb-disassemble/add_regs.c) | 6.1 |
| Page size | [m6.2-virtual-memory/lab1-page-size/pagesize_starter.c](m6.2-virtual-memory/lab1-page-size/pagesize_starter.c) | 6.2 |
| maps parser | [m6.2-virtual-memory/lab2-maps-parser/maps_parser_starter.c](m6.2-virtual-memory/lab2-maps-parser/maps_parser_starter.c) | 6.2 |
| mmap touch | [m6.2-virtual-memory/lab3-mmap/mmap_touch_starter.c](m6.2-virtual-memory/lab3-mmap/mmap_touch_starter.c) | 6.2 |
| FCFS scheduler | [m6.3-scheduling/lab3-fcfs-simulator/sched_fcfs_starter.c](m6.3-scheduling/lab3-fcfs-simulator/sched_fcfs_starter.c) | 6.3 |
| Process input | [m6.3-scheduling/lab3-fcfs-simulator/testdata/processes.txt](m6.3-scheduling/lab3-fcfs-simulator/testdata/processes.txt) | 6.3 |
| stat compare | [m6.4-filesystems/lab1-stat-compare/stat_compare_starter.sh](m6.4-filesystems/lab1-stat-compare/stat_compare_starter.sh) | 6.4 |
| fstat tool | [m6.4-filesystems/project37-inode-lab/fstat_starter.c](m6.4-filesystems/project37-inode-lab/fstat_starter.c) | 6.4 |
| Cache matrix | [m6.5-caches-interrupts/lab1-cache-matrix/cache_matrix_starter.c](m6.5-caches-interrupts/lab1-cache-matrix/cache_matrix_starter.c) | 6.5 |

```bash
./scripts/verify-part-06.sh
```

Useful commands:

```bash
gcc -S -O0 -fno-omit-frame-pointer file.c
objdump -d -M intel a.out
cat /proc/self/maps
cat /proc/interrupts
```

Prerequisite: [Part 5 exit gate](../../part-05-linux-systems-programming/README.md#part-exit-gate).

# Part 5 Labs

Hands-on starter code for Part 5 modules.

| Lab | File/Directory | Module |
|-----|----------------|--------|
| errno | [m5.1-syscalls/lab3-errno/errno_starter.c](m5.1-syscalls/lab3-errno/errno_starter.c) | 5.1 |
| fork | [m5.2-fork-exec/lab1-fork/fork_starter.c](m5.2-fork-exec/lab1-fork/fork_starter.c) | 5.2 |
| exec | [m5.2-fork-exec/lab2-exec/exec_starter.c](m5.2-fork-exec/lab2-exec/exec_starter.c) | 5.2 |
| pipe + fork | [m5.3-pipes/lab1-pipe-fork/pipe_fork_starter.c](m5.3-pipes/lab1-pipe-fork/pipe_fork_starter.c) | 5.3 |
| dup2 | [m5.3-pipes/lab2-dup2/dup2_starter.c](m5.3-pipes/lab2-dup2/dup2_starter.c) | 5.3 |
| condition variable | [m5.4-pthreads-advanced/lab1-condvar/condvar_starter.c](m5.4-pthreads-advanced/lab1-condvar/condvar_starter.c) | 5.4 |
| thread pool | [m5.4-pthreads-advanced/lab3-thread-pool/](m5.4-pthreads-advanced/lab3-thread-pool/) | 5.4 |
| TCP echo server | [m5.5-networking/lab1-echo-server/echo_server_starter.c](m5.5-networking/lab1-echo-server/echo_server_starter.c) | 5.5 |
| TCP echo client | [m5.5-networking/lab2-echo-client/echo_client_starter.c](m5.5-networking/lab2-echo-client/echo_client_starter.c) | 5.5 |
| HTTP parse | [m5.5-networking/lab3-http/http_parse_starter.c](m5.5-networking/lab3-http/http_parse_starter.c) | 5.5 |
| select | [m5.6-event-driven/lab1-select/select_starter.c](m5.6-event-driven/lab1-select/select_starter.c) | 5.6 |
| inotify | [m5.6-event-driven/lab2-inotify/inotify_starter.c](m5.6-event-driven/lab2-inotify/inotify_starter.c) | 5.6 |

```bash
./scripts/verify-part-05.sh
```

Use `strace` extensively in this part:

```bash
strace -f -e trace=process,network,file ./your_program
```

Prerequisite: [Part 4 exit gate](../../part-04-linux-user-space/README.md#part-exit-gate).

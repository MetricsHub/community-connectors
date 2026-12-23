The **Linux - Processes (ps)** connector monitors individual processes of a Linux system with the standard `ps` command, run over SSH or locally. For each process that matches your filters, it reports the CPU time and CPU usage, the resident and virtual memory, the number of threads and the time since the process started.

## What is reported for each Linux process

- **CPU**: time consumed since the process started, and usage between two collections, where 100% is one full processor core. A multithreaded process can go above it.
- **Memory**: resident memory, in bytes and as a share of the physical memory, and virtual memory.
- **Threads** and **running time**: a running time that starts again from zero reveals a restart.

The disk and network activity of the processes is not collected. For the host as a whole, use [Linux System](../Linux/Linux.md).

## Choose the processes to monitor

This connector is never activated automatically: add it to the resource under `additionalConnectors`, with filters. Without a filter, it reports every process, kernel threads included.

| Variable | Compared with | Example |
| --- | --- | --- |
| `matchName` | Short name, as in `ps -o comm` | `^nginx$` |
| `matchCommand` | Full command line with its arguments | `catalina\.base=/opt/shop` |
| `matchUser` | User that runs the process | `^postgres$` |

A process must match all the filters that are set. The expressions are case-insensitive and match any part of the text, unless you anchor them with `^` and `$`. Linux truncates the short name to 15 characters, and all Java programs are named `java`: use `matchCommand` in these cases.

To follow several applications on the same host, declare the connector several times, each with its own identifier and filters.

If the resource has no `connectors` property, only the connectors that you add are used. To keep the ones that MetricsHub detects, [Linux System](../Linux/Linux.md) for example, also set `connectors: ['#system', '#hardware']`.

## What the Linux host needs

The host needs `/bin/ps` from the *procps* package, as in the common distributions. The `ps` of BusyBox (Alpine Linux, small appliances) does not accept the options used: install the *procps* package there.

If only the processes of the monitoring user appear, `/proc` is probably mounted with the `hidepid` option. Add the user to the group given by the `gid` option of that mount.

## Limits

- A process is identified by its PID. After a restart, it is a new process, with a new history.
- A process that is not running is absent rather than reported as failed, so alert on missing data. When the application is a systemd service, [Linux - Service (systemctl)](../LinuxService/LinuxService.md) reports explicitly that it is stopped or failed.

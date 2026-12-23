The **Linux - Service (systemctl)** connector monitors the systemd services of a Linux system with the `systemctl` command, run over SSH or locally. It reports whether each service is running, stopped, starting, stopping or failed.

## What is reported for each systemd service

- **State**: running, dead (stopped), failed, start pending, stop pending, or exited. *Exited* is normal for a service that runs a command once and then stays active without a process, such as many boot-time services. A service that systemd keeps restarting after a crash is seen as *start pending* between two attempts.
- **Active or not**: a service that reloads its configuration still counts as active.
- **Loaded or not**: a service is reported as not loaded when it is masked, or when its unit file is missing or invalid.

Stopped services remain visible: the connector reads both the units that systemd holds in memory and the unit files installed on the disk. The exception is the instances of a template, such as `getty@tty1`: they are only listed while systemd holds them in memory.

The connector covers the system services only, not the timers, sockets and mounts, nor the services of the user sessions (`systemctl --user`). It does not measure the CPU and memory of a service: use [Linux - Processes (ps)](../LinuxProcess/LinuxProcess.md).

## Select the services to monitor

This connector must be added to the resource explicitly, under `additionalConnectors`, with the `serviceNames` variable. By default, it reports every service of the system, including those that are stopped on purpose.

`serviceNames` is a case-insensitive regular expression, compared with the name of the service without the `.service` suffix. It matches any part of the name, so anchor it to be exact:

- `^(sshd|nginx|postgresql)$` for these three services only
- `^getty@` for all the instances of a template

When the resource has no `connectors` property, adding this connector turns off the automatic detection of the others. Set `connectors: ['#system', '#hardware']` to keep it.

Names differ between distributions: the SSH server is `sshd` on Red Hat Enterprise Linux and `ssh` on Debian and Ubuntu. List them with:

```bash
/usr/bin/systemctl list-unit-files --type=service
```

## Which Linux systems are supported?

Any distribution that runs systemd and provides `/usr/bin/systemctl`, for example Red Hat Enterprise Linux 7 and later. Systems based on SysV init, Upstart or OpenRC are not covered. Neither are the older Debian and Ubuntu systems where the command only exists as `/bin/systemctl`, because `/bin` is not yet merged into `/usr/bin`.

The connector only reads the state of the services, with `systemctl list-units`, `list-unit-files` and `show`. It needs no `sudo` rule.

In a container, `systemctl` usually has no systemd to talk to: monitor the host instead.

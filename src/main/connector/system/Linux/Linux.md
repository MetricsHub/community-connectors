The **Linux System** connector monitors the operating system of Linux servers and virtual machines: CPU, memory, swap, file systems, disk activity, network traffic and uptime. MetricsHub reads `/proc` and `/sys` and runs a few standard commands over SSH, or directly on the machine where it is installed. There is no agent to deploy on the monitored hosts.

## What is monitored on the Linux host

- **CPU**: time and usage of each logical processor, split between user, nice, system, I/O wait and idle. A high I/O wait points to slow storage rather than to a lack of CPU. The current frequency of each logical processor is reported too, where Linux gives it: on x86 and on the other physical machines that manage the frequency of their processors. In a virtual machine, it is usually the nominal frequency, which does not change, or nothing at all. It is not reported on IBM Z, nor on the partitions of IBM Power. The time stolen by the hypervisor from a virtual machine is not reported.
- **Memory**: used, free, buffers and cache. The cache is counted apart, so a server that caches files does not look short of memory.
- **Swap**: used and free space of each swap device or file, pages swapped in and out, minor and major page faults
- **File systems**: used, free and reserved space of each mounted device
- **Disks**: throughput, operations and busy time of each whole disk (`sd*`, `hd*`, `vd*`, `xvd*`, `nvme*`, `mmcblk*`, and `sata*` and `sas*` on Synology DSM)
- **Network**: traffic, errors, dropped packets and speed of each network card
- **System**: uptime, distribution and kernel version. An uptime that restarts from zero reveals a reboot.

The connector reports figures, not failures. For the health of the hardware, add [SmartMon Tools](../../hardware/SmartMonLinux/SmartMonLinux.md) for the disks, [lm_sensors](../../hardware/lmsensors/lmsensors.md) for the temperatures and fans, and [Linux - Network (ip)](../../hardware/LinuxNetwork/LinuxIPNetwork/LinuxIPNetwork.md) for the link status of the network cards.

To follow an application, use [Linux - Processes (ps)](../LinuxProcess/LinuxProcess.md) or [Linux - Service (systemctl)](../LinuxService/LinuxService.md).

## Which Linux distributions are supported?

The common distributions, such as Red Hat Enterprise Linux, SUSE, Debian and Ubuntu, and Alpine Linux, whose commands come from BusyBox: `uname -o` must answer `GNU/Linux` or `Linux`.

On older systems and on Alpine Linux, where `ip` or the recent options of `df` are missing, it falls back to `/proc/net/dev` and to the POSIX output of `df`.

On Alpine Linux, the tools for an AI assistant that rely on `ps` or `df` may need the *procps* and *coreutils* packages, and those that rely on systemd, or on the packages of `dpkg` or `rpm`, do not work.

Synology DSM works too, with an account of the *administrators* group, the only ones that can log in with SSH. On old versions such as DSM 5, whose commands come from BusyBox, some of the tools for an AI assistant do not work. The available updates are shown on no version of DSM, and the installed packages only on old versions such as DSM 5: DSM 7 has neither `dpkg` nor `rpm` packages.

## Prepare the Linux host

Create an ordinary user that can log in with SSH, with a password or a key. All the metrics are collected without `root` and without `sudo`.

Only the tools that an AI assistant can run through MetricsHub, such as reading the journal or restarting a service, may need `sudo`. SFTP, which the SSH servers of Linux allow by default, gives those that show the available updates and the packages of snap and flatpak their dates.

To check the account:

```bash
ssh metricshub@server01 'uname -o; df -PT; cat /proc/diskstats'
```

## File systems, disks and interfaces that are left out

- **NFS and SMB shares**, `tmpfs` and other file systems that are not on a device in `/dev`.
- **ZFS datasets**
- **Snap packages** and other `squashfs` images, which are read-only and always 100% full.
- **Disk activity of partitions, LVM volumes and software RAID** (`dm-*`, `md*`). Their file systems are reported.
- **Virtual interfaces**: bonds, bridges, VLANs, container interfaces and the loopback. The members of a bond are measured one by one.

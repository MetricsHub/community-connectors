The **Linux - Network (ifconfig)** connector monitors the network cards of Linux systems that only have the legacy `ifconfig` command, from the *net-tools* package. It reports the traffic and the errors of each network card with `ifconfig`, and its link status, speed and duplex mode with `ethtool`. The commands are run over SSH or locally.

`ifconfig` is deprecated in favor of the `ip` command, and a minimal installation of Red Hat Enterprise Linux no longer includes it since version 7. This connector is still useful for older servers and appliances without `ip`.

## What is monitored on each network card

- **Link status**: a cable unplugged, or a switch port that is disabled
- **Speed and duplex mode**: for example a gigabit port that fell back to 100 Mb/s or half duplex
- **Traffic**: packets and bytes, received and transmitted
- **Errors**: total of the receive and transmit errors

Only the enabled interfaces that are backed by a device are discovered, including the virtual cards of a virtual machine. The loopback, bonds, bridges, VLANs and VPN tunnels are not.

## ifconfig or ip: which connector to use?

You do not have to choose: when `/sbin/ip` works, [Linux - Network (ip)](../LinuxIPNetwork/LinuxIPNetwork.md) replaces this connector automatically. The `ip` version also covers the VPN interfaces, and gets the link status even when `ethtool` is missing.

If the resource is configured with SNMP and its agent answers, [MIB-2 for Linux](../../MIB2Linux/MIB2Linux.md) replaces both.

## Prepare the Linux host

- `/sbin/ifconfig` must be present, and `/sys` mounted: the connector uses it to tell the network cards from the bonds, bridges and tunnels.
- Install `ethtool`. Here, it is the only source of the link status: without `/usr/sbin/ethtool`, you only get the traffic and the errors.
- `ifconfig` needs no privilege. Run `ethtool` with `sudo` when it refuses to answer to the monitoring account.

This command, run with the monitoring account, must show the *Speed*, *Duplex* and *Link detected* lines:

```bash
/usr/sbin/ethtool eth0
```

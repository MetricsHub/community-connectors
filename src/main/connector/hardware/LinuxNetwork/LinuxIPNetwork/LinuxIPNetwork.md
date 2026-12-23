The **Linux - Network (ip)** connector monitors the network cards and the VPN interfaces of a Linux system with the `ip` command of *iproute2* and with `ethtool`, run over SSH or locally. It reports a link that goes down, a port that negotiated the wrong speed or half duplex, transmission errors, and the traffic of each interface.

## Which network interfaces are monitored?

- **Network cards**: every interface backed by a device, whatever its name (`eth0`, `ens192`, `enp3s0f1`), including the virtual cards of a virtual machine and the members of a bond
- **VPN interfaces**: WireGuard, IPsec (XFRM interfaces), and OpenVPN, through a TUN device or its kernel module (DCO)

For each of them: link status, packets and bytes in both directions, and the total of the errors. The negotiated speed and the duplex mode come from `ethtool`, for network cards only.

Bonds, bridges, VLANs, TAP devices and the interfaces of containers are left out, as well as the loopback. The members of a bond are monitored individually, so the loss of one of them is visible even though the bond still works.

## Prepare the Linux host

- `/sbin/ip` must be present. It is part of the *iproute2* package, installed by default on current distributions.
- Install `ethtool` to get the speed and the duplex mode. Without it, the link status still comes from `ip`.
- The statistics need no privilege. Test `ethtool` with the monitoring account, and only configure `sudo` for it when it is refused. Virtual cards often have no speed to report, even to root.

```bash
/usr/sbin/ethtool eth0
```

## Which connector to use for Linux network interfaces?

| Connector | When |
| --- | --- |
| Linux - Network (ip) | Systems with `ip`. It replaces the *ifconfig* one when both could run |
| [Linux - Network (ifconfig)](../LinuxIfConfigNetwork/LinuxIfConfigNetwork.md) | Old systems without `ip` |
| [MIB-2 for Linux](../../MIB2Linux/MIB2Linux.md) | SNMP is configured on the resource and the agent answers. It then takes precedence over this connector, but ignores the VPN interfaces |

[Linux System](../../../system/Linux/Linux.md) also reports the traffic of the network cards, as part of the operating system. It reports neither the link status and the duplex mode, nor the VPN interfaces.

## Limits

- An interface must be enabled to be discovered. An enabled port without a cable is reported as down: disable the ports that you do not use (`ip link set dev eth3 down`). A port disabled after its discovery is reported as missing.
- WireGuard has no connection state: its interface is up as soon as it is enabled, even when no peer answers. Watch its traffic too.

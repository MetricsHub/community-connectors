The **MIB-2 Standard SNMP Agent - Network Interfaces - Linux** connector monitors the physical network cards of a Linux server through its SNMP agent, usually `snmpd` from Net-SNMP. It reads the standard interface tables and reports the link status, the speed, the traffic and the errors of each card. It needs no SSH access and no account on the server.

## Which Linux network interfaces are monitored?

The connector keeps the interfaces that are enabled and whose name is the one of a network card:

- `eth0`
- `ens192`, `enp3s0f1`, `eno1`, `enx...`
- `em1`, `p2p1`
- `vmnic0`

For each of them, it reports a link that goes down, the speed, the bytes and packets in both directions, the errors and the discarded packets.

Bonds, bridges, VLAN interfaces (`ens192.100`), Wi-Fi cards, tunnels and the interfaces of containers are ignored, as well as cards with a custom name. The members of a bond are monitored one by one, which shows the loss of a link that the bond hides.

## Prepare snmpd on the Linux server

As installed by Debian or Fedora, for example, `snmpd` does not give access to the interface tables: the default community only sees the description of the system. On Debian, the agent also listens on the loopback address only. Edit `/etc/snmp/snmpd.conf`, and replace the `agentAddress` line if there is one:

```text
agentAddress udp:161
view metricshub included .1.3.6.1.2.1.1
view metricshub included .1.3.6.1.2.1.2
view metricshub included .1.3.6.1.2.1.31
rocommunity <community> <metricshub-address> -V metricshub
```

Then restart the service (`systemctl restart snmpd`) and allow UDP port 161 from MetricsHub in the firewall. An SNMP v3 user works too, with the same view.

To check the result from the MetricsHub host:

```bash
snmpwalk -v2c -c <community> <server> 1.3.6.1.2.1.31.1.1.1.1
```

## No interface is found, although SNMP works

Look at the output of the command above. It must show the names of the interfaces (`ifName`), such as `eth0`:

- If it shows nothing, the view of `snmpd` leaves out `1.3.6.1.2.1.31`. The connector then uses the descriptions of the interfaces (`1.3.6.1.2.1.2.2.1.2`), but when Net-SNMP is built with the PCI library, as in [the Debian package](https://salsa.debian.org/debian/net-snmp/-/blob/master/debian/control), they hold [the vendor and model of the PCI card](https://github.com/net-snmp/net-snmp/blob/master/agent/mibgroup/if-mib/data_access/interface_linux.c), and the connector does not recognize the card.
- If the cards have a custom name, the connector does not recognize them either.

When you cannot change the view or the names, exclude the `MIB2Linux` connector from the resource, and:

- If SSH is available, [Linux - Network (ip)](../LinuxNetwork/LinuxIPNetwork/LinuxIPNetwork.md) is then selected.
- With SNMP only, force [MIB-2 Network Interfaces](../MIB2/MIB2.md) (`+MIB2`), which does not filter the interfaces by name. It may also list bridges and other virtual interfaces.

## SNMP or SSH for the network cards of Linux?

| Connector | When |
| --- | --- |
| MIB-2 for Linux | The server is monitored with SNMP only |
| [Linux - Network (ip)](../LinuxNetwork/LinuxIPNetwork/LinuxIPNetwork.md) | SSH is available. It also reports the duplex mode and the VPN interfaces, and does not depend on the names of the cards |
| [Linux - Network (ifconfig)](../LinuxNetwork/LinuxIfConfigNetwork/LinuxIfConfigNetwork.md) | SSH, on old systems without `ip` |

When both SNMP and SSH are configured on the resource and the agent answers, the SNMP connector is the one that runs. For CPU, memory and file systems, add [Linux System](../../system/Linux/Linux.md), which requires SSH.

Network switches that run Linux are covered by [Ethernet Switch with Sensors](../MIB2Switch/MIB2Switch.md).

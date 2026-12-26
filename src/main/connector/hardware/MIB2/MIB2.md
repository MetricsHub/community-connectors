The **MIB-2 Standard SNMP Agent - Network Interfaces** connector monitors the network ports of any device that implements the standard interface tables of SNMP: MIB-2 (`ifTable`) and, when available, IF-MIB (`ifXTable`). It reports the link status, the speed, the traffic and the errors of each Ethernet or Fibre Channel port, whatever the vendor of the device.

It is a generic connector, for devices that have no better one: routers and firewalls without sensors or without an inventory (ENTITY-MIB), storage systems, management cards, appliances, and also HP-UX, OpenVMS and Tru64 hosts with an SNMP agent. Linux and Windows hosts have their own variants, listed below.

## What is monitored on the network ports

- **Link status**: a port that goes down, or that the device reports as in test
- **Speed** of the link
- **Traffic**: bytes and packets, received and transmitted. The 64-bit counters are used when the device has them
- **Errors and discarded packets**: a bad cable or transceiver, a saturated port

Ports are identified by the name and the alias (the description typed by the network administrator) that the device publishes.

Only the ports in service are discovered: those that are administratively enabled and whose hardware is present. Loopback interfaces, tunnels, VLAN interfaces and aggregated links are left out when the device declares them with their own type. The duplex mode is not reported.

The chassis, fans, power supplies and temperatures are not reported.

## Prepare the SNMP agent of the device

1. Enable SNMP v2c or v3 on the device, with a **read-only** community or user. SNMP v1 also works, but cannot read the 64-bit counters.
2. If the agent restricts what the community or the user can read, include `1.3.6.1.2.1.2` (interfaces) and `1.3.6.1.2.1.31` (names, aliases and 64-bit counters).
3. Allow UDP port 161 from MetricsHub to the device.

To check the access:

```bash
snmpwalk -v2c -c <community> <device> 1.3.6.1.2.1.2.2.1.8
```

The command must list one line per interface: `1` is up, `2` is down.

## Which MIB-2 connector to use?

| System | Connector |
| --- | --- |
| Ethernet switch with an inventory (ENTITY-MIB) | [Ethernet Switch with Sensors](../MIB2Switch/MIB2Switch.md) |
| Other managed Ethernet switch | [Generic Ethernet Switch](../GenericSwitchEnclosure/GenericSwitchEnclosure.md) |
| Router or firewall with standard sensors and an inventory (ENTITY-MIB) | [Router with Sensors](../MIB2Router/MIB2Router.md) |
| Linux host | [MIB-2 for Linux](../MIB2Linux/MIB2Linux.md) |
| Windows host | [MIB-2 for Windows](../MIB2NT/MIB2NT.md) |
| Anything else | This one |

MetricsHub makes this choice itself. The switch and router connectors replace this one when they match, and so do many vendor connectors. The others run beside it.

On HP-UX, it takes over from two MetricsHub Enterprise connectors: *HP-UX - Network*, based on commands, and *HP-UX - Network (WBEM)*. Exclude `MIB2` from the resource to use one of them instead.

## Limits

- A port that is enabled but not connected is reported as down. Disable the unused ports on the device (`shutdown` on many switches). A port that is disabled after its discovery is reported as missing.
- Ports are tracked by their SNMP index (`ifIndex`). Some devices renumber their ports when they restart, and the ports then look like new ones. Make the index persistent if the device allows it, for example with [`snmp-server ifindex persist`](https://www.cisco.com/c/en/us/support/docs/ip/simple-network-management-protocol-snmp/28420-ifIndex-Persistence.html) on Cisco IOS.

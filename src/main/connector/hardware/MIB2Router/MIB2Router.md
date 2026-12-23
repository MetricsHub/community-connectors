The **Router with Sensors (SNMP)** connector monitors the hardware of a router or a firewall through standard SNMP tables: MIB-2 and IF-MIB for the network ports, ENTITY-MIB for the chassis, and ENTITY-SENSOR-MIB (RFC 3433) for the temperatures, the fans and the voltages. It is independent of the vendor, and suits devices for which MetricsHub has no dedicated connector.

## What is monitored on the router or firewall

- **Chassis**: vendor, model, serial number and firmware version, when the device publishes them
- **Temperatures, fans and voltages**: the value of each sensor, and the sensors that the device declares as non-operational
- **Network ports**: a link that goes down, the speed, the traffic, the errors and the discarded packets of each enabled Ethernet, Fibre Channel, ATM, DSL, Frame Relay or MPLS interface

Standard SNMP has no overall health for the chassis, and ENTITY-SENSOR-MIB publishes no threshold. The connector therefore reports the temperature, but cannot tell which value is too high: set the alert thresholds in your observability platform.

Routing protocols, VPN sessions, firewall rules, CPU and memory are not covered. Power supplies are only visible through their fan, voltage or temperature sensors.

## Is your router or firewall supported?

It is if its SNMP agent answers for these three tables: interfaces, sensors and physical entities. Many devices do not have the sensors, and some only fill in a part of them: Palo Alto Networks firewalls, for example, [publish temperatures and fan speeds only](https://docs.paloaltonetworks.com/pan-os/11-1/pan-os-admin/monitoring/snmp-monitoring-and-traps/supported-mibs/entity-sensor-mib).

```bash
snmpwalk -v2c -c <community> <router> 1.3.6.1.2.1.2.2.1.2
snmpwalk -v2c -c <community> <router> 1.3.6.1.2.1.99.1.1
snmpwalk -v2c -c <community> <router> 1.3.6.1.2.1.47.1.1.1
```

- All three answer: this connector is selected.
- The sensors (second command) or the physical entities (third one) are missing: [MIB-2 Network Interfaces](../MIB2/MIB2.md) monitors the ports, without the chassis and the sensors. If the device runs Linux, set `host.type` to `network`: otherwise [MIB-2 for Linux](../MIB2Linux/MIB2Linux.md) is selected, and ignores the ports that are not named like Linux network cards.

## Prepare SNMP on the router

1. Enable SNMP v2c or v3 with a **read-only** community or user, and restrict it to the address of MetricsHub.
2. If a view limits this access, include `1.3.6.1.2.1.2`, `1.3.6.1.2.1.31`, `1.3.6.1.2.1.47` (ENTITY-MIB, for the chassis and the names of the sensors) and `1.3.6.1.2.1.99`.
3. On a firewall, allow SNMP on the management interface. It is often a separate setting.

## Routers, switches and vendor connectors

This connector is a last resort. It steps aside when a more specific connector reports the ports or the chassis: the connector of a vendor (most of them are in MetricsHub Enterprise), or [Ethernet Switch with Sensors](../MIB2Switch/MIB2Switch.md) for a switch.

A storage system or a management card that publishes the same sensor table may be taken for a router if its type is not declared. Set `host.type` to the right value (`storage` or `oob`) to avoid it.

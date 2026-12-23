The **Generic Ethernet Switch** connector monitors the ports of a managed Ethernet switch through the most basic SNMP tables, MIB-2 and IF-MIB. It suits entry-level and older switches that publish neither an inventory of their hardware nor their sensors.

## What is monitored on the switch

- **Ports**: a link that goes down, the speed, the traffic in both directions, the errors and the discarded packets
- **Switch**: a single entry that groups the ports, named after the system description of the device (`sysDescr`), which usually contains the model and the firmware version

The connector does **not** report temperatures, fans or power supplies, and has no health status for the switch itself. A failed fan is not detected.

## When is this connector used?

MetricsHub tries to do better first:

1. If the switch has a dedicated connector that reports its ports or its chassis (most of these are in MetricsHub Enterprise), this one steps aside.
2. If the switch publishes its inventory (ENTITY-MIB), [Ethernet Switch with Sensors](../MIB2Switch/MIB2Switch.md) is used. It adds the model, the serial number and the sensors.
3. Otherwise, this connector is used, provided that the device answers for BRIDGE-MIB (`1.3.6.1.2.1.17`), which distinguishes a switch from other network devices.
4. A device without BRIDGE-MIB is monitored with [MIB-2 Network Interfaces](../MIB2/MIB2.md), or with [Router with Sensors](../MIB2Router/MIB2Router.md) if it has sensors and an ENTITY-MIB inventory.

An unmanaged switch has no SNMP agent and cannot be monitored. On "smart" or "web-managed" models, check that SNMP exists and is enabled.

## Prepare SNMP on the switch

1. In the administration interface of the switch, enable SNMP and create a **read-only** community, or an SNMP v3 user if the model supports it. Replace the default `public` community.
2. Allow UDP port 161 from MetricsHub to the management address of the switch.
3. Check that both commands return data:

```bash
snmpwalk -v2c -c <community> <switch> 1.3.6.1.2.1.2.2.1.8
snmpwalk -v2c -c <community> <switch> 1.3.6.1.2.1.17.1
```

If only the first one answers, the switch does not implement BRIDGE-MIB, or a view hides it: only its ports are monitored, with [MIB-2 Network Interfaces](../MIB2/MIB2.md).

## Limits

- The ports that are enabled without anything connected are reported as down. This is common on small switches, where all the ports are enabled by default. Disable the ones that you do not use.
- VLAN interfaces and aggregated links are ignored if the switch declares their type correctly. Some models declare everything as Ethernet: these interfaces then appear beside the physical ports.

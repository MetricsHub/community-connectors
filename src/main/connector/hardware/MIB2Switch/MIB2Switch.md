The **Ethernet Switch with Sensors (SNMP)** connector monitors managed Ethernet switches through standard SNMP tables only, so it works with switches of any vendor, such as [Arista EOS](https://www.arista.com/en/support/product-documentation/arista-snmp-mibs) switches. It reports the state and the traffic of the ports, the identity of the chassis, and its temperature, fan and voltage sensors.

## What is monitored on the switch

- **Ports**: a link that goes down, the speed, the traffic in both directions, the errors and the discarded packets. Each port has its name and the description set by the network administrator
- **Sensors**: temperatures, fan speeds and voltages, and the sensors that the switch declares as non-operational
- **Chassis**: vendor, model, serial number and firmware version. For a stack, only one chassis is described, but all the ports and sensors that the stack publishes are monitored

These standard tables have no overall health for the chassis, and no status for the power supplies. The temperatures come without threshold: define yours in your observability platform. VLANs, spanning tree and PoE are not covered.

## Which switches are supported?

The connector relies on these MIBs:

| MIB | OID | Used for |
| --- | --- | --- |
| IF-MIB | `1.3.6.1.2.1.2`, `1.3.6.1.2.1.31` | Ports (required) |
| BRIDGE-MIB | `1.3.6.1.2.1.17` | Recognize a switch (required) |
| ENTITY-MIB | `1.3.6.1.2.1.47` | Chassis, names of the sensors (required) |
| ENTITY-SENSOR-MIB | `1.3.6.1.2.1.99` | Values of the sensors (optional) |

Without ENTITY-SENSOR-MIB, the ports and the chassis are still monitored. Without ENTITY-MIB, [Generic Ethernet Switch](../GenericSwitchEnclosure/GenericSwitchEnclosure.md) is selected instead.

## Prepare SNMP on the switch

1. Create a **read-only** SNMP v2c community or v3 user. On Arista EOS, this is `snmp-server community <community> ro` in configuration mode.
2. If you restrict it with a view, include all the OIDs of the table above.
3. Allow UDP port 161 from MetricsHub to the management address of the switch.

To check that the switch publishes its sensors:

```bash
snmpwalk -v2c -c <community> <switch> 1.3.6.1.2.1.99.1.1
```

On switches running Cumulus Linux, BRIDGE-MIB is [disabled in the default configuration](https://docs.nvidia.com/networking-ethernet-software/cumulus-linux-55/Monitoring-and-Troubleshooting/Simple-Network-Management-Protocol-SNMP/Supported-MIBs) of `snmpd`. Enable it, or the switch is not recognized as such.

## Switches with a dedicated connector

This connector is a last resort: it is not used when another one, dedicated to the vendor, reports the ports or the chassis of the same device. Vendor connectors, most of them in MetricsHub Enterprise, usually see more, such as power supplies and thresholds. Routers and firewalls, which usually have no BRIDGE-MIB, are covered by [Router with Sensors](../MIB2Router/MIB2Router.md).

## Limits

An enabled port without a cable is reported as down. Shut down the unused ports of the switch, so that only real problems remain. Empty transceiver slots that the switch declares as *not present* are ignored.

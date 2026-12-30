The **Redfish (REST)** connector monitors the hardware of servers through [Redfish](https://www.dmtf.org/standards/redfish), the standard REST API that the DMTF defined to replace IPMI. MetricsHub connects over HTTPS to the management card of the server (BMC), whatever the vendor and the operating system. The server is monitored even when it is powered off.

## What is monitored through Redfish

- **Server**: overall health, vendor, model and serial number
- **Processors and memory modules**: health of each CPU and each populated DIMM slot
- **Physical disks**: health of the drives of the `Storage` resource of each system, of the drives that the chassis links to, and of the `SimpleStorage` devices that are not described there
- **Fans, temperatures and voltages**: value and health, with the thresholds of the vendor. A sensor that gives the degrees left before a component is too hot is reported as a heating margin. The connector reads the `ThermalSubsystem`, `PowerSubsystem` and `Sensors` resources, or the `Thermal` and `Power` resources that they replace when the chassis still links to them. A fan with two rotors gives two fans when the BMC has a sensor for the second one
- **Power supplies**: health and rated power
- **Ethernet interfaces**: health, link up or down, and speed

RAID controllers, RAID volumes and the power consumption of the server are not collected.

One Redfish service may describe several servers, or several chassis: each component is identified by its Redfish path, and attached to its own server.

## Generic Redfish or a vendor connector?

This connector sticks to the part of Redfish that vendors have in common. MetricsHub Enterprise has connectors for the Redfish API of Dell iDRAC9, HPE iLO 4 to iLO 7, Supermicro, NVIDIA DGX and a few others. They know the vendor extensions, and automatically replace this one on the servers they recognize. The generic connector is for all other servers, for example those of a white-box vendor.

It is also preferred over [IPMI Over-Lan](../ipmi/IpmiOverLan/IpmiTool.md) when both `http` and `ipmi` are configured on a resource of type `oob`. IPMI remains the choice for older BMCs that have no Redfish service.

## Prepare the BMC

1. Enable Redfish, and HTTPS, in the network services of the BMC, if they are not already.
2. Create an account with the predefined Redfish role **ReadOnly**. The connector changes no setting: it opens a session at each collection, reads, and deletes the session.
3. Open the HTTPS port of the BMC, usually 443, from MetricsHub.

These two requests must return JSON. The first works without an account:

```bash
curl -k https://<bmc-address>/redfish/v1/
curl -k -u metricshub https://<bmc-address>/redfish/v1/Systems
```

Declare the BMC as a separate resource of type `oob`. The connector is not selected on a resource declared as Linux or Windows.

## Limits of the Redfish connector

- **A fan listed twice**: some OpenBMC firmwares describe a fan, with its health, and its tachometer, with its speed, without any link between the two. The connector then reports two fans.
- **A disk listed twice**: a `SimpleStorage` device has no serial number. When its resource does not link to a `Storage` resource, it is recognized as one of the other drives of the server by its name and its model only. When its resource links to a `Storage` that lists no drive, the device is reported, even if the chassis also describes the disk. Once this `Storage` has listed a drive, the device is not reported until MetricsHub restarts, even if the `Storage` becomes empty.
- **Slow with many sensors**: Redfish serves the members of `Sensors` one by one. The discovery of a BMC with hundreds of sensors sends hundreds of requests. The collection only reads the temperatures, the voltages and the tachometers.
- **Missing components**: the connector follows the links of `/redfish/v1/Systems/<id>` and `/redfish/v1/Chassis/<id>`. Check there that the BMC declares the `Processors`, `Memory`, `EthernetInterfaces`, `Storage`, `ThermalSubsystem` or `Sensors` resource that you expect.

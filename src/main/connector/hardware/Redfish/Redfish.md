The **Redfish (REST)** connector monitors the hardware of servers through [Redfish](https://www.dmtf.org/standards/redfish), the standard REST API that the DMTF defined to replace IPMI. MetricsHub connects over HTTPS to the management card of the server (BMC), whatever the vendor and the operating system. The server is monitored even when it is powered off.

## What is monitored through Redfish

- **Server**: overall health, vendor, model and serial number
- **Processors and memory modules**: health of each CPU and each populated DIMM slot
- **Physical disks**: health of the disks, if the BMC exposes them in one of the two places that the connector reads (see the limits below)
- **Fans, temperatures and voltages**: value and health, with the thresholds of the vendor
- **Power supplies**: health and rated power
- **Ethernet interfaces**: health, link up or down, and speed

RAID controllers, RAID volumes and the power consumption of the server are not collected.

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

- **No fan, temperature or power supply**: the connector reads them in the `Thermal` and `Power` resources of each chassis. The DMTF deprecated both in 2020 in favor of `ThermalSubsystem` and `PowerSubsystem`. A firmware that only serves the new resources leaves these components out, voltages included. This is now the default of OpenBMC. Check that `/redfish/v1/Chassis/<id>/Thermal` exists on your BMC.
- **No disks**: the connector finds the disks in the `SimpleStorage` resource of the system, and in the `Drives` links of the chassis. The disks that a BMC lists only under the `Storage` resource are not discovered.
- **Several servers behind one service**: components are identified by their Redfish ID only, and two nodes that use the same IDs are confused. Monitor each node through its own BMC.

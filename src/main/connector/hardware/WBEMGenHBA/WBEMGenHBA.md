The **WMI - HBA** connector monitors the Fibre Channel ports of a Windows server, through the WMI classes that the driver of the HBA (*host bus adapter*) publishes. These classes follow the standard Fibre Channel HBA API. The connector therefore works the same way with adapters of different vendors, such as Emulex and QLogic, and needs no vendor utility.

## What is monitored on the Fibre Channel ports

- **Link**: a port that lost its link, because of a cable, an SFP or a switch port
- **Port state**: a port in error, set offline, or left in diagnostics or loopback mode
- **Speed**: the negotiated speed, so that a port that fell back to a lower speed is visible. Speeds up to 32 Gb/s are recognized. A 64 Gb/s port is monitored without its speed.
- **Traffic**: frames sent and received, and error frames. They are only reported when the driver counts them.

Each port is identified by its *World Wide Port Name* (WWPN), the same as in the zoning of the SAN switches, with the manufacturer and the model of the adapter.

The temperature and optical power of the SFP modules are not reported. Neither are iSCSI and SAS adapters.

## Complete the monitoring of the SAN access

This connector stops at the port of the server. Two others complete it on the same host:

- [WMI - LUN](../WBEMGenLUN/WBEMGenLUN.md) counts the paths that remain to each multipath disk. A healthy port does not prove that the LUNs are reachable through it.
- [WMI - Network](../WBEMGenNetwork/WBEMGenNetwork.md) covers the Ethernet ports, including those used for iSCSI.

## Does my HBA driver provide the WMI classes?

Run this command on the server, in PowerShell opened as administrator:

```powershell
Get-CimInstance -Namespace root\wmi -ClassName MSFC_FCAdapterHBAAttributes | Format-Table Manufacturer, Model, DriverVersion
```

It must list the adapters. *Not supported* means that no driver of the host publishes the class: there is no Fibre Channel HBA, or its driver does not implement this interface. In the second case, install the driver of the HBA or server vendor.

The account used by MetricsHub must be able to read the `root\WMI` namespace remotely.

## Limits

- Each adapter must publish its port attributes and its port statistics. A port without statistics is not monitored.
- A virtual machine does not see the physical adapters of its host: monitor the host itself.

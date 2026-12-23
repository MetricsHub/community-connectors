The **WMI - Network** connector monitors the network adapters of a Windows computer through WMI, as hardware. It tells whether each port has a link, at which speed, and whether it has errors. It uses the counters that the network drivers publish through NDIS, the network driver interface of Windows, and needs no vendor software.

## What is monitored on the network adapters

- **Link**: a port whose cable is unplugged, or whose switch port is down
- **Speed** of the link, so that a 10 Gb/s port that negotiated 1 Gb/s is visible
- **Errors**: packets that the adapter failed to send or receive
- **Traffic**: bytes and packets sent and received
- **Adapter status**: an adapter that is closing or not ready, when its driver reports it

Each adapter is identified by its name in Windows, with its MAC address.

## Which adapters are left out?

The connector looks for physical ports. It ignores the adapters whose name contains *Virtual*, such as those that Hyper-V creates on its host, the WAN miniports of Windows, and the adapters that only exist in software, such as those of many VPN clients. Wi-Fi adapters are included when their driver presents them as Ethernet. In a virtual machine, the adapter that the hypervisor presents is reported like a physical one, unless its name contains *Virtual*.

A physical port that is not used, but still enabled, is reported with its link down. Disable the unused ports in Windows, or ignore them in your alerts.

## WMI, SNMP, or Windows System?

- [Windows System](../../system/Windows/Windows.md) reports the traffic and the errors of all the network interfaces, virtual ones included, but not the state of the link. Both connectors can run together: this one adds the hardware view.
- [MIB-2 Standard SNMP Agent - Network Interfaces - Windows](../MIB2NT/MIB2NT.md) replaces this connector when the resource has SNMP credentials and the SNMP service of Windows answers. To keep the WMI version, configure only WMI or WinRM for the host.
- [WMI - HBA](../WBEMGenHBA/WBEMGenHBA.md) covers the Fibre Channel ports.

## Check the access to the NDIS classes

The account used by MetricsHub needs remote access to two WMI namespaces: `root\CIMv2`, and `root\WMI`, which is easily forgotten. This command shows the link state that the connector reads, where 0 is connected and 1 is disconnected:

```powershell
Get-CimInstance -Namespace root\wmi -ClassName MSNdis_MediaConnectStatus | Format-Table InstanceName, NdisMediaConnectStatus
```

An adapter that is not in this list, because it is disabled for example, has no link state in MetricsHub.

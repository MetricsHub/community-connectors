The **MIB-2 Standard SNMP Agent - Network Interfaces - Windows** connector monitors the network adapters of a Windows system through the SNMP service of Windows. It reads the standard MIB-2 interface tables and reports the link status, the speed, the traffic and the errors of each adapter. It needs no Windows account, only an SNMP community: the service supports SNMP v1 and v2c, not v3.

## Should you use SNMP or WMI on Windows?

Prefer WMI. The SNMP service is not installed by default, and Microsoft documents it as [deprecated in Windows 10 and 11](https://learn.microsoft.com/en-us/troubleshoot/windows-client/networking/cannot-install-snmp-wmisnmpprovider). [WMI - Network](../WBEMGenNetwork/WBEMGenNetwork.md) monitors the physical adapters without any additional component, and WMI is also required by [Windows System](../../system/Windows/Windows.md) and the other Windows connectors.

This connector remains useful when SNMP is the only protocol allowed to the server. If a resource is configured with both SNMP and WMI, and the SNMP service answers, this connector takes over from [WMI - Network](../WBEMGenNetwork/WBEMGenNetwork.md).

## What is monitored on the Windows network adapters

- **Link status**: a cable that is unplugged or a switch port that goes down
- **Speed** of the link
- **Traffic**: bytes and packets, received and transmitted
- **Errors and discarded packets**

Windows lists many entries that are not network cards as Ethernet interfaces. The connector removes the WAN miniports, the QoS and filter drivers, the virtual switches and the virtual adapters of Microsoft, such as the *Hyper-V Virtual Ethernet Adapter* of a Hyper-V host or the adapter of a NIC team, as well as the disabled adapters. The virtual adapters of other vendors, such as VPN clients, may remain, and so may those of Microsoft when Windows translates their names without any accented or non-Latin character. The duplex mode is not reported.

## Prepare the Windows SNMP service

1. Install the SNMP service. On Windows Server, in a PowerShell console opened as administrator:

   ```powershell
   Install-WindowsFeature SNMP-Service -IncludeManagementTools
   ```

   On Windows 10 and 11:

   ```powershell
   Add-WindowsCapability -Online -Name "SNMP.Client~~~~0.0.1.0"
   ```

2. Open `services.msc`, then the properties of **SNMP Service**. In the **Security** tab, add a community with the **READ ONLY** rights.
3. In the same tab, add the address of MetricsHub to the hosts from which SNMP packets are accepted. Depending on the version of Windows, only the local host may be allowed at first.
4. Allow UDP port 161 from MetricsHub in the Windows firewall.

If the **Security** tab is missing, make sure that the SNMP management tools are installed (`-IncludeManagementTools` on Windows Server), then close the console and open it again.

To check the access from another machine:

```bash
snmpwalk -v2c -c <community> <server> 1.3.6.1.2.1.2.2.1.2
```

## Limits

An adapter that is enabled without a cable is reported as down. Disable the adapters that are not used in **Network Connections**.

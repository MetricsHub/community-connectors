The **Windows IPMI (WMI)** connector monitors the hardware of physical Windows servers through the IPMI driver and provider that Microsoft includes in Windows Server. The driver talks to the management card of the server (BMC), and the provider publishes its sensors as WMI classes in the `root\hardware` namespace. No vendor agent is needed.

## Which hardware problems are detected?

- **Overheating and cooling**: temperatures and fan speeds, compared to the thresholds of the BMC, and thermal margins
- **Voltages** out of range
- **Power supplies**: failure, predicted failure, lost input
- **Processors and memory**: internal errors, thermal trip, ECC and parity errors
- **Disk bays, batteries** and other devices for which the BMC has a state sensor
- **Power consumption** of the server, when the BMC measures it

The model and serial number of the server come from Windows. What the BMC does not measure is absent, in particular RAID volumes and network ports. For the disks that Windows handles directly, add [WMI - Disks](../../WBEMGenDiskNT/WBEMGenDiskNT.md).

## Prepare the Windows server

The provider is installed with Windows, and Plug and Play installs its driver when the BIOS declares the BMC.

1. In Device Manager, look for **Microsoft ACPI Generic IPMI Compliant Device** or **Microsoft SMBIOS Generic IPMI Compliant Device**.
2. If it is missing on a server that has a BMC, create it from an elevated command prompt:

   ```bat
   rundll32 ipmisetp.dll,AddTheDevice
   ```

3. If the Microsoft driver does not start, look for the IPMI driver of another vendor: the two may conflict, and one of them must be disabled.
4. Give MetricsHub an account that can read `root\hardware` and `root\cimv2` remotely, over WMI or WinRM. Local administrators can. For another account, grant the access to both namespaces in the **WMI Control** console (`wmimgmt.msc`). The connector only runs queries.

The following PowerShell command must list the sensors:

```powershell
Get-CimInstance -Namespace root\hardware -ClassName NumericSensor | Select-Object Description, CurrentReading
```

## Limits of the Microsoft IPMI provider

- Virtual machines usually have no BMC, and the connector is not activated on them.
- A numeric sensor that reads 0 is taken for a sensor without a reading, and ignored. A fan that stops therefore has no speed anymore, instead of a speed of 0: also alert on missing data. In the same way, a thermal margin of exactly 0 is not reported.
- Nothing is collected when Windows is down. To be independent of the operating system, query the BMC over the network with [Redfish (REST)](../../Redfish/Redfish.md) or [IPMI Over-Lan](../IpmiOverLan/IpmiTool.md). If the same resource has both WMI and IPMI credentials, Windows IPMI (WMI) is used and IPMI Over-Lan is not.

For a workstation without a BMC, see [Libre Hardware Monitor](../../LibreHardwareMonitor/LibreHardwareMonitor.md).

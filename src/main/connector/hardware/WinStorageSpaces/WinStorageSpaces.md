The **Windows Storage Spaces (WMI)** connector monitors the local disks and the volumes of Windows Server 2012, Windows 8 and later. It uses the WMI provider of the Windows Storage Management API, the one behind the `Get-PhysicalDisk` command of PowerShell. Despite its name, it does not require Storage Spaces: it is the standard connector for the disks that Windows handles directly.

## What is monitored on the disks and volumes

- **Physical disks**: disks that are failed, degraded, or no longer communicating, and failures predicted by the disk itself
- **SSD wear**: remaining endurance of the drive
- **Read and write errors** of each disk
- **Temperature** of the disks. When the disk does not give its maximum temperature, the connector uses 65 and 70 °C as warning and critical limits for an SSD, 41 and 50 °C for a hard disk.
- **Volumes**: file systems that need a scan or a repair, size and free space

Windows and the disks do not always provide the wear, the errors and the temperature: these are then missing.

The storage pools and the virtual disks of Storage Spaces are **not** monitored: a mirror that lost its redundancy is not reported as such. An AI assistant connected to MetricsHub can query the pools, the virtual disks and the repair jobs on demand. The software RAID on dynamic disks is not covered either: see [Windows - DiskPart](../DiskPart/DiskPart.md).

## Which disks are covered?

The connector reports the hard disks and SSDs that Windows sees on a SCSI, SAS, SATA, ATA or NVMe bus. It leaves out:

- LUNs over Fibre Channel or iSCSI: see [WMI - LUN](../WBEMGenLUN/WBEMGenLUN.md) for their paths
- the logical drives that a RAID controller presents on a *RAID* bus. The disks behind such a controller are hidden from Windows: use the connector of the controller.
- USB disks, and persistent memory on its own *SCM* bus
- disks whose media type is unspecified, which is usual in virtual machines. Their volumes are still reported.

A disk must also be listed in `Win32_DiskDrive`, with the same serial number. If a disk is missing in MetricsHub, in particular a disk of a storage pool, look for it with `Get-CimInstance Win32_DiskDrive`. `Get-PhysicalDisk` alone does not prove that it is covered.

On Windows Server 2008 R2 and earlier, use [WMI - Disks](../WBEMGenDiskNT/WBEMGenDiskNT.md) and [Windows - DiskPart](../DiskPart/DiskPart.md). When this connector works, it replaces both.

## Account needed on the Windows host

Use an administrator account. With a standard account, Windows lists the disks but refuses their reliability counters: temperature, wear and errors are then missing. Prefer a domain account: [User Account Control](https://learn.microsoft.com/en-us/windows/win32/wmisdk/user-account-control-and-wmi) restricts the local accounts that connect remotely over WMI, even those of the Administrators group.

To see what Windows knows about the disks, run this in PowerShell opened as administrator:

```powershell
Get-PhysicalDisk | Get-StorageReliabilityCounter | Format-Table DeviceId, Temperature, Wear, ReadErrorsTotal, WriteErrorsTotal
```

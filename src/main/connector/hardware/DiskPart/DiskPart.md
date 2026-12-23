The **Windows - DiskPart** connector monitors the volumes of a Windows system with `DISKPART.EXE`, the disk partitioning utility included in Windows. It reports the status and size of each volume, and in particular the state of the software RAID that Windows builds on dynamic disks. It is a last resort: MetricsHub uses it only when no other connector reports the logical disks of the host.

## What is detected on the Windows volumes

- **Lost redundancy**: a mirrored or RAID-5 volume with a missing or failed disk (`Failed Rd` in DiskPart), before a second disk fails
- **Failed volumes**
- **Resynchronization**: a volume that is rebuilding or regenerating, reported as degraded until it ends

CD-ROM, DVD and removable volumes are ignored.

DiskPart only knows the RAID made by Windows. Behind a hardware RAID controller, the volume stays *Healthy* when a disk of the array fails: use the connector of the controller. Physical disks and free space are not reported. For free space, use [Windows System](../../system/Windows/Windows.md).

## Which connector to use for the disks of a Windows host

- **Windows Server 2012, Windows 8 and later**: [Windows Storage Spaces (WMI)](../WinStorageSpaces/WinStorageSpaces.md) reads the volumes and the physical disks through the Storage provider of Windows. It replaces this connector, even when Storage Spaces is not used.
- **Windows Server 2008 R2 and earlier**: this connector covers the volumes, and [WMI - Disks](../WBEMGenDiskNT/WBEMGenDiskNT.md) covers the physical disks.

Dynamic disks are the exception. Microsoft has [deprecated them](https://learn.microsoft.com/en-us/windows/compatibility/vds-is-transitioning-to-windows-storage-management-api) in favor of Storage Spaces, and the Storage provider does not support them. If a recent server still has a mirror or a RAID-5 set on dynamic disks, force this connector with `+DiskPart` to follow its state, in addition to the other one. In the other direction, DiskPart does not support Storage Spaces.

## Account needed to run DiskPart

Windows requires that the account be a member of the local **Administrators** group. The connector runs one DiskPart script, which contains `list volume` and `exit`, and changes nothing on the disks.

To see what the connector reads, run this in a Command Prompt opened as administrator:

```bat
echo list volume | diskpart
```

## Limits

- The connector reads the text of DiskPart in English. It selects code page 437 to obtain it. If no volume appears on a localized Windows, check the language of the output.
- DiskPart truncates long labels, and rounds the sizes.
- Each collection starts DiskPart on the host, which can take many seconds on a system with many disks.

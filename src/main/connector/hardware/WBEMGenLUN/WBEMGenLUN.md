The **WMI - LUN** connector counts the paths to each multipath disk of a Windows server. It reads the information that Windows Multipath I/O (MPIO) publishes through WMI. When a cable, a switch or an array controller fails, MPIO keeps the disk online through the other paths and the application sees nothing. This connector shows that the redundancy is gone.

## What is reported for each multipath LUN

- **Number of paths** to the LUN
- **Identification**: MPIO disk number, serial number to find the LUN on the storage array, and the drive letters and labels of the volumes that it holds

The capacity, performance and health of the LUN are not reported. The free space of the volumes comes from [Windows System](../../system/Windows/Windows.md), and the health of the LUN from the connector of the storage array.

## Alert on a missing path

The connector does not know how many paths your configuration should have, and sets no threshold. Create an alert with the number that you expect, for example fewer than 4 paths. The usual causes of a missing path are the zoning, the cabling and the adapters. [WMI - HBA](../WBEMGenHBA/WBEMGenHBA.md) shows which Fibre Channel port of the server is down.

MPIO removes a LUN that lost all its paths, after 20 seconds by default (`PDORemovePeriod`). Its path count is then missing rather than zero, so also alert on missing data.

## Prepare MPIO on the Windows server

The connector is only activated when MPIO manages at least one disk:

1. Install the *Multipath I/O* feature of Windows Server, if it is missing: `Install-WindowsFeature Multipath-IO`.
2. Let MPIO claim the disks, as the vendor of the array describes. This is done either with the generic module of Microsoft (MSDSM) or with the module of the vendor (DSM).
3. Check the result in a Command Prompt opened as administrator:

```bat
mpclaim -s -d
```

The command must list the MPIO disks. Add a disk number, as in `mpclaim -s -d 0`, to see its paths.

The account used by MetricsHub needs remote access to the `root\WMI` namespace, for the `MPIO_DISK_INFO` class, and to `root\CIMv2`, for the volumes.

## Limits

- Volumes are only named when they have a drive letter. A LUN mounted in a folder, or used as a *Cluster Shared Volume*, is monitored but shown with *No Volumes*.
- Multipath software that does not rely on the MPIO of Windows is not covered.
- On Linux, use [Linux - Multipath](../LinuxMultipath/LinuxMultipath.md).

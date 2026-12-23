The **WMI - Disks** connector reports the disks that are about to fail on a Windows system. It reads through WMI the S.M.A.R.T. failure prediction that the disk itself raises, for the disks that Windows handles directly. It is mostly useful on Windows Server 2008 R2 and earlier, where the newer Storage provider of Windows does not exist.

## What is detected on the disks

- **Predicted failures**: a disk that announces its own failure through S.M.A.R.T. Replace it while it still works.
- **Disk status**: a disk that Windows reports as degraded or in error
- **Inventory**: model and size of each disk, and the storage controller that it is attached to

S.M.A.R.T. is read as a verdict only. The individual attributes, such as reallocated sectors, power-on hours, temperature and wear, are not collected. Neither are the volumes and their free space: use [Windows System](../../system/Windows/Windows.md).

## Which disks are covered?

The disk must expose `MSStorageDriver_FailurePredictStatus`, a class that the storage driver of Windows provides. The connector ignores the disks that are not local physical disks:

- multipath disks, and disks behind Emulex or QLogic adapters, which are LUNs of a storage array
- the logical drives of HP RAID controllers

The disks behind a hardware RAID controller are hidden from Windows: monitor them with the connector of the controller. The drivers of NVMe drives may not provide this class.

## WMI - Disks or Windows Storage Spaces?

On Windows Server 2012, Windows 8 and later, use [Windows Storage Spaces (WMI)](../WinStorageSpaces/WinStorageSpaces.md), whether or not you use Storage Spaces. It adds NVMe drives, temperatures, SSD wear, error counts and volumes. MetricsHub makes this choice itself: when both work, this connector is left out.

## Check that Windows reads S.M.A.R.T.

Run this command on the host, in PowerShell opened as administrator:

```powershell
Get-CimInstance -Namespace root\wmi -ClassName MSStorageDriver_FailurePredictStatus | Format-Table InstanceName, Active, PredictFailure
```

*Not supported* means that no disk driver of this host provides the prediction. The connector then has nothing to monitor. In the setup of some computers, S.M.A.R.T. must also be enabled in the BIOS.

The account used by MetricsHub must be able to read the `root\WMI` namespace remotely, in addition to `root\CIMv2`.

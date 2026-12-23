The **WMI - Battery** connector monitors the batteries that Windows knows about, through the `Win32_Battery` WMI class. These are the internal battery of a laptop or a tablet, and a UPS (*uninterruptible power supply*) that is connected to the computer and that Windows shows as a battery.

## What is reported for each battery

- **Status**: a battery that Windows reports in error, degraded, about to fail (*Pred Fail*), or with no communication
- **Charge**: percentage of the full charge that remains
- **Remaining time**: how long the computer can still run at its present load. On external power, Windows often gives no estimate, and the value is then missing.

The wear of the battery (its full charge capacity compared with its design capacity), its temperature and its voltage are not reported.

A computer that runs on battery is not reported as a failure: the status of the battery remains good. To be warned of a power cut, alert on a charge that goes down or a short remaining time.

## Is my UPS covered?

A UPS is covered when it is connected to this computer and Windows displays its battery, as it does for a laptop. The test is the same query as the one of the connector:

```powershell
Get-CimInstance Win32_Battery | Format-List DeviceID, Name, Status, EstimatedChargeRemaining, EstimatedRunTime
```

If the command returns nothing, the connector is not activated: the UPS has no data connection to the computer, or its driver does not present it as a battery.

A UPS with a network management card is better monitored directly, as a resource of its own, with [Generic UPS](../GenericUPS/GenericUPS.md) over SNMP. It also covers all the servers that the UPS feeds, not only the one at the end of the cable.

The cache battery of a RAID controller is not visible here: it is reported by the connector of the controller.

## Supported Windows versions

`Win32_Battery` exists in Windows Vista, Windows Server 2008 and later. The connector reads this class only, in the `root\CIMv2` namespace.

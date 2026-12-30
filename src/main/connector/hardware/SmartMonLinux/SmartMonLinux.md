The **SmartMon Tools** connector monitors the health of the hard disks and SSDs of a Linux system through S.M.A.R.T., with the `smartctl` and `smartd` commands of [smartmontools](https://www.smartmontools.org/). It reports the disks that predict their own failure, those that can no longer be read, and the early warning signs: reallocated sectors, pending sectors and read or write errors.

## What is monitored on each disk

- **Predicted failure**: the overall S.M.A.R.T. health assessment made by the disk itself
- **Failed disk**: a short read of the device with `dd` returns an I/O error
- **Warning signs** on ATA and SATA disks: reallocated and pending sectors, and the attributes about errors, failures, bad blocks and timeouts. A value that keeps growing is a reason to replace the disk, even if its health is still *PASSED*
- **Error counters** on SAS and SCSI disks: corrected and uncorrected errors, for reads and writes
- **NVMe health** on NVMe drives: remaining life (from *Percentage Used*), available spare blocks, and media and data integrity errors
- **Temperature**, with a warning at the trip temperature declared by the disk (SAS and SCSI), or at 53 °C when it declares none. For NVMe drives, the warning and critical temperatures declared by the drive, if any

The wear (remaining life) of the SATA and SAS SSDs is not reported.

## Disks behind a RAID controller and virtual disks

The disks that `smartd` finds behind a hardware RAID controller, listed as `/dev/bus/0`, are ignored: on a host where `smartd` finds no other disk, the connector is not detected. Monitor them through the management card of the server, or with the connector for the RAID controller, such as *LsiLogic MegaRAID SAS* in the Enterprise edition. Some of these connectors, like *LSI sas2ircu Managed Raid Controllers*, replace this one on the host when they are activated. The disks of virtual machines have no useful S.M.A.R.T. data.

The disks behind a controller that `smartd` finds under another device, because a line of `smartd.conf` names it with a `-d` option (`/dev/sda -d megaraid,0`, `/dev/twa0 -d 3ware,1`), are monitored one by one. Each is identified by the device and the option, such as `/dev/sda megaraid,00`. They have no read test: the device is then the RAID volume or the controller, not the disk.

The connector no longer monitors disks behind a JMicron RAID controller that `smartd` labels `jmb39x_disk_*`. The label does not identify the controller variant. Guessing the `smartctl` option could cause a write to the RAID volume. Disks connected through a `[USB JMicron]` bridge remain supported.

For the space and the activity of the disks, use [Linux System](../../system/Linux/Linux.md).

## Set up smartmontools

1. Install the *smartmontools* package. `smartctl` and `smartd` must be in `/usr/sbin`.
2. Check that `smartd.conf` contains `DEVICESCAN`, or one line per disk: the connector monitors the disks that `smartd` finds. The `smartd` service does not need to run.
3. Let the monitoring account run `smartd`, `smartctl` and `dd` as root, with `sudo`: S.M.A.R.T. commands and raw reads are refused to other users.
4. Check that this command prints *is SMART capable* for each disk:

   ```bash
   sudo /usr/sbin/smartd -q onecheck
   ```

## Limits and troubleshooting

- **Repeated test emails**: remove `-M test` from `smartd.conf`. It sends an email each time `smartd` starts, and the connector starts it at each collection.
- **Disks that never spin down**: the connector reads the disks at each collection, even when they are in standby.
- **Disk status unknown**: the account is not allowed to run `dd` as root, or the disk is behind a RAID controller.

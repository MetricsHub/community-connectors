The **Linux - Multipath** connector monitors the paths between a Linux server and its SAN storage, with the `multipath` command of *Device Mapper Multipath* (DM Multipath, or DM-MPIO). For each LUN, it reports how many paths are available, so that you notice a lost path while the remaining ones still hide the problem from the applications.

## What is monitored on each multipath device

The connector counts the active paths of each multipath device, over all its path groups, active and standby, down to 0 when all have failed. The count drops when:

- an HBA port, a cable or an SFP fails
- a switch port or a zone of the SAN fabric is changed or lost
- a controller of the disk array restarts or fails

Only the count is exported. To see which paths remain, with their SCSI address and device name (such as `sdc`), use the `metricshub` command line, or an AI assistant connected to MetricsHub.

The connector does not know how many paths you expect, and does not raise an alarm by itself: alert on a count below its normal value, for example fewer than 4 paths. The latency and the throughput of the paths are not measured. To find out which end is at fault, also monitor the disk array and the HBAs with their own connectors.

## Prepare DM Multipath on the Linux server

1. Install DM Multipath: *device-mapper-multipath* on Red Hat Enterprise Linux and its derivatives, *multipath-tools* on Debian and Ubuntu.
2. Configure it. On Red Hat Enterprise Linux:

   ```bash
   mpathconf --enable --with_multipathd y
   ```

3. Let the monitoring account run `multipath` as root, with `sudo`. The utility refuses to run as another user, even to list the paths.

The connector is activated when this command, the one it runs, lists at least one device:

```bash
sudo multipath -l
```

`multipath -l` reads the state known by the kernel and does not probe the paths. The `multipathd` service must be running to detect the paths that fail or come back when there is no I/O.

## Limits

- The LUNs managed by Dell PowerPath are not visible to `multipath`: the *EMC PowerPath (powermt)* connector of the Enterprise edition covers them.
- A LUN is identified by its name in `multipath`: an alias such as `mpatha`, or the WWID. Renaming the alias creates a new LUN in MetricsHub.

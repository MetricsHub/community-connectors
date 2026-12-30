The **Linux IPMI (ipmitool)** connector reads the server's management controller (BMC) through the Linux IPMI driver or directly over the management network. On Linux, automatic detection runs `ipmitool -I open bmc info` and looks for `IPMI Version`. For a management card, select the native IPMI transport in the resource configuration below.

## What the connector reports

- **Cooling**: temperatures and fan speeds, with the warning and critical thresholds stored in the BMC, and thermal margins
- **Voltages**, with their lower and upper warning and critical limits
- **Power supplies**: failure, predicted failure, loss of AC input
- **Processors and memory**: internal errors, thermal trip, correctable and uncorrectable ECC errors
- **Disk bays, batteries, add-in cards and blades**, if the vendor gave them a sensor
- **Chassis**: power, cooling and drive faults, open cover, and vendor, model and serial number
- **Power consumption**, if the BMC has a sensor in watts

For discrete sensors, the connector reads the current `States Asserted` section of the verbose SDR output. A fault can be active even if the BMC omits `Sensor Reading` or `Assertions Enabled`. Event history and enabled event masks do not trigger alerts. A sensor explicitly marked unavailable provides no current reading. Linux inventory commands only supplement hardware details over SSH.

The enclosure keeps the combined board, chassis and BIOS status. Individual fan states are also available on the fan monitor. A power supply failure appears on the affected supply. The connector uses `hw.status{hw.type="other_device"}` for redundancy groups and other decoded board sensors. Their `device_type` is `Redundancy` or `IPMI Sensor`. A group reporting full redundancy returns to `ok`. These groups are separate from physical fan and power supply counts.

The Linux ipmitool path preserves percentage readings as `hw.fan.speed_ratio` on a scale from 0 to 1. For example, 14.90 percent becomes 0.149. A fan's speed reading takes precedence over a second duty cycle reading for the same fan. Only actual RPM readings populate `hw.fan.speed`. Zero is a valid measurement. An unavailable sensor provides no measurement. A speed percentage alone does not determine health.

The list depends on the server model: `ipmitool` only shows what the vendor has instrumented. Degraded RAID sets and network links are not visible. An AI assistant connected to MetricsHub can also read the hardware event log of the BMC, with the `eventLog` tool of the connector.

## Prepare ipmitool on Linux

1. Install the *ipmitool* package.
2. Load the kernel modules that create `/dev/ipmi0`, now and at each boot:

   ```bash
   printf 'ipmi_msghandler\nipmi_devintf\nipmi_si\n' | sudo tee /etc/modules-load.d/ipmi.conf
   sudo systemctl restart systemd-modules-load
   ```

3. Let the monitoring account run `ipmitool` with `sudo`, as only `root` can normally open `/dev/ipmi0`.

To check the Linux IPMI driver and permissions, run this command and look for *IPMI Version*:

```bash
sudo ipmitool -I open bmc info
```

## When ipmitool does not find the BMC

- **Could not open device at /dev/ipmi0**: the modules are not loaded, or the machine has no BMC. Virtual machines and most desktop PCs have none. On such a PC, [lm_sensors](../../lmsensors/lmsensors.md) reads the temperatures instead.
- **Dell PowerEdge**: a security setting of the BIOS, *In-Band Manageability Interface*, hides the BMC from the operating system. See the [Dell article](https://www.dell.com/support/kbdoc/en-us/000247770/ipmi-ipmi-failures-due-to-bios-in-band-manageability-security-setting).

## Choose the access method

### Linux with SSH or local commands

Use `host.type: linux` and configure SSH or local commands. The default transport is `commandLine`. Detection and collection both honor the configured sudo command. When privilege elevation is necessary, enable `useSudo` and include `ipmitool` in `useSudoCommands` if you restrict the list.

If you already select specific connectors, include `LinuxIpmiTool` in that list. With automatic detection, a failed probe leaves other hardware connectors such as `lmsensors` eligible. A successful probe takes precedence over `IpmiTool` on the same resource. Remove any forced duplicate IPMI selection when switching to automatic detection.

On Linux, instantaneous DCMI power takes precedence, including a reading of zero watts. If the command is unsupported, the response is invalid or power monitoring is deactivated, the connector falls back to SDR power when available. Both sources feed a single enclosure energy counter. With neither reading available, the connector skips the energy update.

Over SSH, the connector reads system memory from `MemTotal` in `/proc/meminfo`. It reads Linux block device sizes from `lsblk` independently of FRU capacities. A RAID array can expose a single logical device while IPMI lists several physical members. For each sensor family without a numeric IPMI reading, it checks `/sys/class/hwmon` for temperatures, fan speeds or voltages. If hwmon exposes no temperature channel, it checks `/sys/class/thermal`. A channel that reports a fault, is disabled or cannot be read stays in the inventory without a measurement. A fan speed of zero is a valid reading.

Version 3.5 identifies sysfs sensors by device and channel. Existing sysfs monitors may receive new IDs once on upgrade. Renumbering hwmon devices or thermal zones then leaves the IDs unchanged. If multiple channels share the same identity and cannot be distinguished, the connector skips them to protect their history. IPMI sensor IDs are unchanged.

### Additional hardware inventory over SSH

The connector groups logical CPUs by `physical_package_id` and reads the highest `cpuinfo_max_freq` per socket. If no usable maximum is available, it can read the firmware's **Max Speed** from SMBIOS. The connector keeps IPMI readings and health states. When socket numbering differs, it uses an unambiguous match or a common maximum across sockets. An ambiguous maximum stays unset.

For processor and DIMM details, the optional command is `/usr/sbin/dmidecode -t 4,17`. Include `dmidecode` in `useSudoCommands` if the account requires elevation and is authorized for this command. Without DMI access, readable data from `/proc/cpuinfo` and `/sys` still contributes to inventory. The connector uses DMI system and board attributes. Inventory found only in Linux carries no IPMI health verdict.

A disk's `hw.physical_disk.size` is reported in bytes when the IPMI entity maps to a FRU with capacity or Linux can identify the disk uniquely. The SSH inventory uses matching serial numbers or a controller, port and bay label from `/sys/class/enclosure` when the serial is missing. Ambiguous matches leave the capacity unset. The connector never pairs disks by list order or by bay number alone. Use `system.disk.limit` for capacities visible to the operating system.

### Direct management access

For a management card, set `host.type: oob`, configure the `ipmi` protocol and select `transport: ipmi`. This replaces the Linux detection command with the native IPMI test. No SSH login or Linux commands are needed.

When upgrading from 3.2, replace the forced `+LinuxIpmiTool` selection on BMC resources with this configuration. Keep any unrelated connector selections. This example uses the MetricsHub 3.9.09 resource syntax.

```yaml
resources:
  management-card:
    attributes:
      host.name: bmc.example.org
      host.type: oob
    protocols:
      ipmi:
        username: monitor
        password: "<configured IPMI password>"
    additionalConnectors:
      LinuxIpmiTool:
        uses: LinuxIpmiTool
        force: false
        variables:
          transport: ipmi
```

The same connector ID is used for both transports. Setting `force: false` lets normal detection rules suppress duplicate collection by the generic `IpmiTool`. The SEL and chassis identification tools require Linux access.

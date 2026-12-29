The **Linux IPMI (ipmitool)** connector reads the server's management controller (BMC) through the Linux IPMI driver or directly over the management network. Select it explicitly with `connectors: [ +LinuxIpmiTool ]` on the monitored resource.

## What the connector reports

- **Cooling**: temperatures and fan speeds, with the warning and critical thresholds stored in the BMC
- **Voltages**, with their lower and upper warning and critical limits
- **Power supplies**: failure, predicted failure, loss of AC input
- **Processors and memory**: internal errors, thermal trip, correctable and uncorrectable ECC errors
- **Disk bays, batteries, add-in cards and blades**, if the vendor gave them a sensor
- **Chassis**: power, cooling and drive faults, open cover, and vendor, model and serial number
- **Power consumption**, if the BMC has a sensor in watts

For discrete sensors, the connector reads the current `States Asserted` section of the verbose SDR output. A fault can be active even if the BMC omits `Sensor Reading` or `Assertions Enabled`. Event history and enabled event masks do not trigger alerts. A sensor explicitly marked unavailable provides no current reading. Linux inventory commands only supplement hardware details over SSH.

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

For in-band access, use `host.type: linux` and configure SSH or local commands. If SSH requires privilege elevation, enable `useSudo` and include `ipmitool` in `useSudoCommands` when you restrict the list. The connector prefers instantaneous DCMI power and uses the SDR reading when DCMI is unavailable.

Over SSH, the connector reads system memory from `MemTotal` in `/proc/meminfo`. It uses `lsblk` when the FRU inventory lacks complete disk sizes. For each sensor family without a numeric IPMI reading, it checks `/sys/class/hwmon` for temperatures, fan speeds or voltages. If hwmon supplies no temperature, it checks `/sys/class/thermal`. A fan speed of zero is a valid reading.

### Additional hardware inventory over SSH

The connector groups logical CPUs by `physical_package_id` and reads the highest `cpuinfo_max_freq` per socket. If no usable maximum is available, it can read the firmware's **Max Speed** from SMBIOS. The connector keeps IPMI readings and health states. When socket numbering differs, it uses an unambiguous match or a common maximum across sockets. An ambiguous maximum stays unset.

For processor and DIMM details, the optional command is `/usr/sbin/dmidecode -t 4,17`. Include `dmidecode` in `useSudoCommands` if the account requires elevation and is authorized for this command. Without DMI access, readable data from `/proc/cpuinfo` and `/sys` still contributes to inventory. The connector uses DMI system and board attributes and matches disk metadata by unique serial number. Inventory found only in Linux carries no IPMI health verdict.

### Direct management access

For direct access, set `host.name` to the BMC address, use `host.type: oob` and configure the `ipmi` protocol with the BMC credentials. This mode uses only the native IPMI source. The command-line tools for SEL and chassis identification require Linux access.

Choose one IPMI connector per resource to avoid duplicate measurements. [IPMI Over-Lan](../IpmiOverLan/IpmiTool.md) also supports direct access.

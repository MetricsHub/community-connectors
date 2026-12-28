The **lm_sensors** connector monitors the temperatures, the fan speeds and the voltages of a Linux system with the `sensors` command of [lm-sensors](https://github.com/lm-sensors/lm-sensors), run over SSH or locally. It reads the sensors that the Linux kernel exposes, and works on workstations, white-box servers and industrial PCs that have no management card.

## What lm_sensors reports

- **Temperatures**: CPU packages and cores (`coretemp` for Intel, `k10temp` for AMD), motherboard, NVMe drives and any other chip whose kernel driver exposes a temperature, with the maximum and critical values when the chip gives them
- **Fans**: speed, with the minimum configured in the chip, or 500 RPM when there is none. A fan that stops after MetricsHub has seen it spinning is reported at 0 RPM
- **Voltages**: value, with the lower and upper limits of the chip
- **Computer**: manufacturer, model, serial number and BIOS version, from `dmidecode`

The power, current and humidity sensors of the chips are ignored. There is no information on power supplies, memory modules or disk failures.

## When is lm_sensors used?

This is a last resort connector: MetricsHub only activates it when no other connector reports fans on the same host. The data from a management card or from IPMI, such as [IPMI Over-Lan](../ipmi/IpmiOverLan/IpmiTool.md) and [Linux IPMI (ipmitool)](../ipmi/LinuxIpmiTool/LinuxIpmiTool.md), is more complete and better labeled.

It runs next to [SmartMon Tools](../SmartMonLinux/SmartMonLinux.md) and [Nvidia-Smi](../NvidiaSmi/NvidiaSmi.md): the temperature of a drive whose kernel driver exposes it (NVMe) is then reported by both SmartMon Tools and lm_sensors.

[AMD Radeon](../AMDRadeon/AMDRadeon.md) reports the fan of the graphics card, and is thus enough to disable this connector. To get both, force it:

```yaml
connectors: [ '#hardware', '#system', '+lmsensors' ]
```

## Set up lm_sensors on the Linux host

1. Install the package: *lm_sensors* on Red Hat Enterprise Linux and Fedora, *lm-sensors* on Debian and Ubuntu.
2. Run `sensors-detect` as root, and accept the default answers. It finds the kernel modules that your hardware needs, and offers to load them at boot.
3. Check the result with the monitoring account:

   ```bash
   /usr/bin/sensors
   ```

`sensors` needs no privilege, but `/usr/sbin/dmidecode` must run as root, with `sudo`. Without it, the sensors are still reported, but not the model and serial number of the computer.

## Limits

- Virtual machines generally have no sensors: monitor the physical host.
- A fan at 0 RPM looks like an empty fan header: no speed is reported for a fan that has been stopped since MetricsHub started. No speed is ever reported at 0 RPM for the fan of a graphics card, which stops when the card is idle.
- A motherboard set to stop a fan at low temperature triggers alerts when it does so. Hide this fan with an `ignore` statement in `/etc/sensors.d`, or turn that setting off in the BIOS.
- Some motherboards leave inputs unconnected, or need a correction factor: absurd voltages and temperatures come from there. Fix or hide them with `compute` and `ignore` statements in `/etc/sensors.d`. The connector follows this configuration.
- The temperatures and the voltages are named after the chip and the label: changing a label creates a new sensor in MetricsHub. The fans are named after the chip and their number (`fan1`), whatever their label.

The **Raspberry Pi Hardware** connector monitors the CPU temperature and the cooling fan of a Raspberry Pi, and identifies the board by its model and serial number. It reads the files that the Linux kernel exposes in `/sys`, over SSH or locally: there is no package to install and no `sudo` rule to add.

## What is monitored on the Raspberry Pi

- **CPU temperature**, with a warning at 80 °C and a critical threshold at 85 °C. From 80 °C, the firmware slows the Arm cores down; at 85 °C, it slows down the GPU too. Crossing the first threshold means that the board needs better cooling and no longer runs at full speed. The Raspberry Pi 3 Model B+ also has a soft limit, 60 °C by default, from which it reduces its clock speed: on this model, alert at a lower temperature.
- **Fan speed**, in RPM, when the fan has a tachometer that Linux can read
- **Board**: model, such as *Raspberry Pi 5 Model B*, and serial number

The connector does not report the under-voltage caused by a weak power supply, nor the wear of the SD card. An AI assistant connected to MetricsHub can check the under-voltage and throttling flags on demand, with the `throttleStatus` tool of the connector. The flags come from `vcgencmd`, which the monitoring account may only run as a member of the `video` group.

## Which Raspberry Pi models are supported?

The connector is activated on any board whose Linux device tree gives a model that starts with *Raspberry Pi*. Raspberry Pi OS is not required, as long as the kernel of the distribution exposes the `cpu-thermal` or `soc_thermal` thermal zone.

The fan is mostly a matter of model:

- **Raspberry Pi 5**: the fan plugged into the fan connector of the board, such as the Active Cooler, reports its speed. By default, it is stopped below 50 °C, so a speed of 0 is normal on a cool board. MetricsHub applies its default minimum of 500 RPM to this fan: exclude it from a generic alert on slow fans, and alert on the temperature instead.
- **Earlier models**: a fan powered by the GPIO pins generally has no tachometer visible to Linux, so no fan appears.

## Check the sensors

With the account that MetricsHub uses, these commands must print the model, and the temperature in thousandths of a degree:

```bash
tr -d '\0' < /sys/firmware/devicetree/base/model; echo
cat /sys/class/thermal/thermal_zone*/temp
```

## Complete the monitoring of the Raspberry Pi

This connector is limited to the hardware. For the CPU usage, memory, SD card space and network traffic, MetricsHub also uses [Linux System](../../system/Linux/Linux.md). To follow the program that the board runs, add [Linux - Service (systemctl)](../../system/LinuxService/LinuxService.md) or [Linux - Processes (ps)](../../system/LinuxProcess/LinuxProcess.md).

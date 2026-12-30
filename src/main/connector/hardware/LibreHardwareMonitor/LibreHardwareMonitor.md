The **Libre Hardware Monitor** connector monitors the hardware sensors of Windows PCs and workstations. It reads, through WMI, what [Libre Hardware Monitor](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor) measures: this free program, a fork of Open Hardware Monitor, accesses the sensors of the motherboard, processors, graphics cards and drives. It is meant for machines that have no management card, where Windows alone shows neither temperatures nor fan speeds.

## What Libre Hardware Monitor gives access to

- **Temperatures** of the CPU, GPU, motherboard and drives
- **Fans and voltages**
- **CPU**: average clock speed of the cores, and power
- **GPU** (NVIDIA, AMD, Intel): load, memory, video encoder and decoder, power and PCIe traffic
- **SSD wear**: remaining life of the drives that report it
- **Memory**: size only

There is no health status: a failed disk or a faulty memory module is not reported. Complete it with [WMI - Disks](../WBEMGenDiskNT/WBEMGenDiskNT.md) for the S.M.A.R.T. alerts, and [Windows System](../../system/Windows/Windows.md) for the CPU usage and file systems. On a server with a BMC, prefer [Windows IPMI (WMI)](../ipmi/WmiIpmi/WmiIpmi.md).

## Use version 0.9.4

Libre Hardware Monitor **0.9.4** is the last version that works with this connector. The developers [removed the WMI provider in 0.9.5](https://github.com/LibreHardwareMonitor/LibreHardwareMonitor/issues/2143). Later versions publish no sensor in the `root\LibreHardwareMonitor` namespace, even if the namespace is still there after an upgrade.

Version 0.9.4 relies on the WinRing0 driver. Microsoft Defender may report it as [VulnerableDriver:WinNT/Winring0](https://support.microsoft.com/en-us/windows/security/threat-malware-protection/microsoft-defender-antivirus-alert-vulnerabledriver-winnt-winring0), and Microsoft states that the detection is valid: the driver has a known vulnerability. Take it into account before you deploy the program.

## Set up Libre Hardware Monitor for MetricsHub

1. Start the program as an administrator, and check that the sensors are displayed.
2. In the **Options** menu, select **Run On Windows Startup** and **Start Minimized**. The program must keep running: its sensors disappear from WMI when it is closed. It starts when the user logs on, not when Windows boots: after a restart, nothing is collected until then.
3. Give MetricsHub an account that can read the `root\LibreHardwareMonitor` and `root\cimv2` namespaces remotely, over WMI or WinRM.

This command must list the sensors:

```powershell
Get-CimInstance -Namespace root\LibreHardwareMonitor -ClassName Sensor | Select-Object Name, SensorType, Value
```

## Temperature thresholds

For Intel processors, Libre Hardware Monitor gives the distance to the maximum temperature: the connector deduces the critical threshold of the cores and of the package from it. For the other sensors, the connector sets default values:

| Component | Warning | Critical |
| --- | --- | --- |
| CPU | 80 °C | 90 °C |
| GPU | 85 °C | 100 °C |
| SSD and NVMe drive | 50 °C | 70 °C |
| Hard disk | 45 °C | 60 °C |
| Memory module and network card | 50 °C | 60 °C |
| Power supply | 55 °C | 65 °C |

The other sensors, such as those of the motherboard, have no threshold. Fans and voltages at 0 during the discovery are taken for unused inputs and are not monitored.

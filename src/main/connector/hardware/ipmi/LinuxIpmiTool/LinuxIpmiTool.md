The **Linux IPMI (ipmitool)** connector monitors the hardware of a physical Linux server with the `ipmitool` command, run over SSH or locally. The command asks the management card of the server (BMC) for its sensors through the IPMI driver of the Linux kernel. The network interface of the BMC is not used: no address, no IPMI password, no access to the management network.

## What ipmitool reports about the server

- **Cooling**: temperatures and fan speeds, with the warning and critical thresholds stored in the BMC, and thermal margins
- **Voltages**, with their lower and upper warning and critical limits
- **Power supplies**: failure, predicted failure, loss of AC input
- **Processors and memory**: internal errors, thermal trip, correctable and uncorrectable ECC errors
- **Disk bays, batteries, add-in cards and blades**, if the vendor gave them a sensor
- **Chassis**: power, cooling and drive faults, open cover, and vendor, model and serial number
- **Power consumption**, if the BMC has a sensor in watts

The list depends on the server model: `ipmitool` only shows what the vendor has instrumented. Degraded RAID sets and network links are not visible. An AI assistant connected to MetricsHub can also read the hardware event log of the BMC, with the `eventLog` tool of the connector.

## Prepare ipmitool on Linux

1. Install the *ipmitool* package.
2. Load the kernel modules that create `/dev/ipmi0`, now and at each boot:

   ```bash
   printf 'ipmi_msghandler\nipmi_devintf\nipmi_si\n' | sudo tee /etc/modules-load.d/ipmi.conf
   sudo systemctl restart systemd-modules-load
   ```

3. Let the monitoring account run `ipmitool` with `sudo`, as only `root` can normally open `/dev/ipmi0`.

This is the command that activates the connector. It must print a line with *IPMI Version*:

```bash
sudo ipmitool -I open bmc info
```

## When ipmitool does not find the BMC

- **Could not open device at /dev/ipmi0**: the modules are not loaded, or the machine has no BMC. Virtual machines and most desktop PCs have none. On such a PC, [lm_sensors](../../lmsensors/lmsensors.md) reads the temperatures instead.
- **Dell PowerEdge**: a security setting of the BIOS, *In-Band Manageability Interface*, hides the BMC from the operating system. See the [Dell article](https://www.dell.com/support/kbdoc/en-us/000247770/ipmi-ipmi-failures-due-to-bios-in-band-manageability-security-setting).

## In-band or out-of-band?

This connector stops working with the operating system. To see the hardware of a server that is down or does not boot, monitor its BMC directly, with [Redfish (REST)](../../Redfish/Redfish.md) or [IPMI Over-Lan](../IpmiOverLan/IpmiTool.md). On a resource where both `ssh` and `ipmi` are configured, this connector takes precedence over IPMI Over-Lan.

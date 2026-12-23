The **AMD Radeon (ROCm SMI)** connector monitors AMD GPUs on Linux with `rocm-smi`, the command-line tool of the AMD ROCm software stack. MetricsHub runs the command over SSH or locally, and reports each card of the host, whether it is a Radeon graphics card or an Instinct accelerator.

## What rocm-smi reports for each AMD GPU

- **Utilization** of the GPU, and share of its memory (VRAM) in use
- **Temperatures** at the edge of the chip, at its junction (the hottest point) and in the memory
- **Power** drawn, maximum power allowed and energy consumed
- **Clock speed** of the GPU core
- **Memory bandwidth**
- **Fan speed**, as a percentage of the maximum
- **Voltage**
- **Identity**: model, vendor, serial number and performance level (*auto*, *low*, *high*, *manual*)

The values depend on the card. For example, accelerators with passive cooling have no fan speed, and a value that the card does not support is left out.

The connector sets no temperature threshold, as it does not read any from the card: define your alerts from the specifications of the GPU. ECC errors and the size of the memory are not collected either.

## Prepare the Linux host

1. Install the `amdgpu` driver and the ROCm SMI tool.
2. Add the monitoring account to the `video` and `render` groups, which AMD requires to access the GPU:

   ```bash
   sudo usermod -a -G video,render metricshub
   ```

3. Make `rocm-smi` available in the `PATH`. ROCm is installed in `/opt/rocm`, which is often not in the `PATH` of an SSH command. A symbolic link solves this:

   ```bash
   sudo ln -s /opt/rocm/bin/rocm-smi /usr/local/bin/rocm-smi
   ```

Check it as MetricsHub does, from another machine, without opening an interactive shell:

```bash
ssh metricshub@<host> rocm-smi
```

The output must contain *ROCm System Management Interface*, which activates the connector, and one line per GPU.

## ROCm SMI and AMD SMI

AMD has deprecated ROCm SMI and [recommends AMD SMI](https://rocm.docs.amd.com/projects/rocm_smi_lib/en/latest/) (`amd-smi`) for new deployments. ROCm 10.0 and 10.1 do not include `rocm-smi`, which is back in ROCm 10.2. This connector does not use `amd-smi`: before you upgrade ROCm on a monitored host, make sure that `rocm-smi` is still there.

## Related connectors

Windows hosts are not covered here. On a Windows workstation, [Libre Hardware Monitor](../LibreHardwareMonitor/LibreHardwareMonitor.md) also reads AMD graphics cards. For NVIDIA GPUs, see [Nvidia-Smi](../NvidiaSmi/NvidiaSmi.md). For the rest of the Linux host, see [Linux System](../../system/Linux/Linux.md).

The **Nvidia-Smi** connector monitors the NVIDIA GPUs of Linux and Windows hosts with `nvidia-smi`, the *System Management Interface* command that comes with the NVIDIA driver. MetricsHub runs `nvidia-smi -q` remotely, over SSH or WinRM, or locally. No exporter and no CUDA toolkit are needed.

## What is monitored on each GPU

- **Utilization** of the GPU, and of its video encoder and decoder
- **Memory**: used, reserved and free
- **Temperature**, with a warning at the target temperature and a critical threshold at the slowdown temperature, where the GPU reduces its clocks. For recent GPUs that report their limits as a margin (*T.Limit* in `nvidia-smi -q`), the slowdown temperature is computed from this margin, and so is the warning, at the maximum operating temperature, when the GPU has no target temperature
- **Power** drawn and energy consumed
- **PCIe traffic**, received and transmitted
- **Voltage**, with older drivers only: NVIDIA deprecated it in version 570, which always shows `N/A`, and removed it in version 580
- **Inventory**: model, serial number, UUID, driver, VBIOS and CUDA versions

Inference servers such as vLLM reserve most of the GPU memory in advance. For this reason, the only alert threshold on memory is at 100%.

The connector does not watch ECC errors, Xid errors, NVLink or GPU fans. An AI assistant connected to MetricsHub can check the memory health, the Xid errors and the NVLink state on demand, with the tools of the connector. To monitor ECC errors, Xid errors and NVLink continuously, in a GPU cluster for example, MetricsHub Enterprise has a connector for the NVIDIA DCGM Exporter.

## Supported NVIDIA GPUs

NVIDIA supports `nvidia-smi` on its data center, professional (Quadro) and GeForce products, on Linux and on 64-bit Windows. GeForce cards other than Titan expose much less information. The fields shown as `N/A` by `nvidia-smi -q` are missing in MetricsHub too.

- **Virtual machines**: the NVIDIA driver must be installed in the guest, with a GPU in passthrough or a vGPU.
- **MIG**: the physical GPU is monitored, not its instances. NVIDIA does not provide the utilization of a GPU in MIG mode.

## Prepare the host

1. Install the NVIDIA driver, and run `nvidia-smi` with the account that MetricsHub uses. The command must be in the `PATH` of this account: this is usual on Linux, and on Windows with drivers that put it in `C:\Windows\System32`.
2. On Linux servers without a display, enable the [NVIDIA persistence daemon](https://docs.nvidia.com/deploy/driver-persistence/persistence-daemon.html). Otherwise, the driver unloads the state of an idle GPU, and initializes it again when `nvidia-smi` runs, which makes each collection slower.

Reading the GPUs requires no administrator privilege. Only the tools that read the kernel log or reset a GPU need more.

The CPU, memory and disks of the host come from [Linux System](../../system/Linux/Linux.md) or [Windows System](../../system/Windows/Windows.md). For AMD GPUs, use [AMD Radeon (ROCm SMI)](../AMDRadeon/AMDRadeon.md).

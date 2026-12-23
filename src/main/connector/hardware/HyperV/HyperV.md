The **Hyper-V** connector monitors the virtual machines of a Microsoft Hyper-V host, on Windows Server or Windows. It runs the `Get-VM` cmdlet of the Hyper-V PowerShell module on the host, and reports whether each virtual machine is running, paused or off. Nothing is installed in the virtual machines, and their operating system does not matter.

## What is monitored for each Hyper-V virtual machine

- **State**: on, suspended (the VM is paused) or off. A VM that Hyper-V paused in a critical state, for example because it lost its storage, is reported as suspended.
- **Virtual processors**: the number assigned to the VM
- **Power consumption**: an estimate, when another connector on the same resource monitors the hardware of the host. The power of the host is shared among the running VMs, in proportion to their virtual processors.

Every other Hyper-V state is reported as off. This includes a saved VM, and a VM that is starting or stopping when MetricsHub collects.

The connector does not measure the CPU, memory, disk or network usage of the VMs, and does not check their checkpoints, replication or virtual switches. It does not watch the host either: add [Windows System](../../system/Windows/Windows.md) for its processors, memory and file systems. To see inside a VM, configure its operating system as a resource of its own.

## Which Hyper-V hosts are supported?

Any Windows system with the Hyper-V role and its PowerShell module, that is Windows Server 2012 and later. A management tool such as System Center Virtual Machine Manager is not required.

`Get-VM` returns the virtual machines of the local host only. In a failover cluster, configure every node as a resource: a VM is reported by the node that runs it, and moves to another node with a live migration or a failover.

## Prepare the Hyper-V host

1. Make sure that the Hyper-V PowerShell module is present, in particular when the role was installed without its management tools. On Windows Server, `Install-WindowsFeature -Name Hyper-V-PowerShell` adds it.
2. Add the account used by MetricsHub to the local **Hyper-V Administrators** group of the host. This group can manage every VM, but its members do not become administrators of the host.
3. Make sure that this account may also run commands on the host remotely.

To check the result, run this command with the account:

```powershell
Get-VM | Select-Object VMName, Id, ProcessorCount, State
```

## When no virtual machine appears

- The connector recognizes Hyper-V by the output of `Get-VM`: it is not activated on a host without any virtual machine.
- If `Get-VM` lists the VMs for an administrator but not for the account of MetricsHub, this account is most likely not in the **Hyper-V Administrators** group. An account that is only in the local *Administrators* group may see no VM either, unless its session is elevated.
- Virtual machines are identified by their GUID (the `Id` column of `Get-VM`). Two VMs with the same name are both monitored; their `id` attribute tells them apart.

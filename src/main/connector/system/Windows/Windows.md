The **Windows System** connector monitors the operating system of Windows servers and workstations: CPU, memory, page files, disk space, disk activity, network traffic and uptime. MetricsHub queries Windows Management Instrumentation (WMI), either with the WMI protocol or through WinRM, so no agent is installed on the monitored hosts.

## What is monitored on the Windows host

- **CPU**: time and usage of each logical processor, split between user, privileged and idle time, and its measured frequency, averaged between two collects
- **Memory**: used, free and cached physical memory
- **Page files**: used and free space of each page file, pages read from and written to disk, page faults
- **Disk space**: used and free space of each local volume that has a drive letter
- **Disk activity**: throughput, operations and busy time of each physical disk
- **Network**: traffic, errors, discarded packets and bandwidth of each network interface
- **System**: uptime, edition and build of Windows.

Network drives, removable drives and volumes mounted in a folder are not reported.

The connector reports figures, not failures. For the health of the hardware, see [Windows Storage Spaces (WMI)](../../hardware/WinStorageSpaces/WinStorageSpaces.md), or [WMI - Disks](../../hardware/WBEMGenDiskNT/WBEMGenDiskNT.md) on the systems where the former does not work. To follow an application, use [Windows - Processes (WMI)](../WindowsProcess/WindowsProcess.md) or [Windows - Services (WMI)](../WindowsService/WindowsService.md).

## Which Windows versions are supported?

The CPU figures come from the *Processor Information* performance counters, introduced with Windows Server 2008 R2. Any later version of Windows Server, or Windows 7 and later, provides what the connector reads, except that Windows 7 and Windows Server 2008 R2 do not measure the frequency of the processors. In a virtual machine, Windows usually cannot measure it either, and gives the nominal frequency.

## WMI or WinRM: which protocol to configure?

| Protocol | When to use it | Network ports |
| --- | --- | --- |
| WinRM | MetricsHub runs on Linux, or a firewall separates it from the host | 5985 (HTTP) or 5986 (HTTPS) |
| WMI | MetricsHub runs on Windows, in the same network | 135, and the dynamic RPC ports |

If WinRM does not answer yet, run `winrm quickconfig` as an administrator on the host: it starts the service, creates the HTTP listener and opens the firewall.

## Prepare the account

A member of the local **Administrators** group works with both protocols. For an account with fewer rights:

1. In `wmimgmt.msc`, open the security settings of the `Root\CIMV2` namespace and grant the account **Enable Account** and **Remote Enable**.
2. Add the account to the **Performance Monitor Users** group, because most figures are performance counters.
3. Add it to **Remote Management Users** for WinRM (Windows Server 2012 and later), or to **Distributed COM Users** for WMI.

These rights are enough to monitor the host, not for the tools that AI agents run on it: the ones that read the software, the antivirus, the firewall or Windows Update need a member of the **Administrators** group.

Check the result with that account, over WinRM:

```powershell
$session = New-CimSession -ComputerName server01 -Credential metricshub
Get-CimInstance -CimSession $session -ClassName Win32_PerfRawData_PerfDisk_PhysicalDisk
```

## Troubleshooting

- **Access denied with a local administrator, over WMI**: User Account Control removes the administrator rights of local accounts, other than the built-in *Administrator*, on remote connections. Use a domain account, or grant the rights above.
- **WMI reachable on port 135 but the queries time out**: a firewall blocks the dynamic RPC ports. Enable the *Windows Management Instrumentation (WMI)* rules in the Windows firewall, or switch to WinRM.

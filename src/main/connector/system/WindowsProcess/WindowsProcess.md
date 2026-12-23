The **Windows - Processes (WMI)** connector monitors individual processes of a Windows system through WMI, with nothing to install on the host. For each process that matches your filters, it reports the CPU time and CPU usage, memory, threads, handles, page faults, and the operations and bytes read and written. It suits applications that have no monitoring interface of their own, such as a scheduled job or an in-house program.

## What is reported for each Windows process

- **CPU**: time consumed since the process started, and usage between two collections, where 100% is one full logical processor. A multithreaded process can go above it.
- **Memory**: working set and virtual size. A working set that only grows points to a memory leak.
- **Handles and threads**: a handle count that never stops growing is a common sign of a resource leak on Windows.
- **Input and output**: read and write operations, bytes read and written, and page faults.

The network connections, the response time and the event log messages of a process are not collected. For the host as a whole, use [Windows System](../Windows/Windows.md).

## Choose the Windows processes to monitor

This connector is never activated automatically: add it to the resource, with filters. Without a filter, it reports every process, and there can be hundreds of them.

| Variable | Compared with | Example |
| --- | --- | --- |
| `matchName` | Name of the executable, with its extension | `^sqlservr\.exe$` |
| `matchCommand` | Full command line with its arguments | `w3wp\.exe.*-ap "Shop"` |
| `matchDomain` | Domain of the user, or name of the computer for a local account | `^CORP$` |
| `matchUser` | User that runs the process, without the domain | `^svc_shop$` |

A process must match all the filters that are set. The expressions are case-insensitive and match any part of the text, unless you anchor them with `^` and `$`. Use `matchCommand` when several programs share an executable: the application pools of IIS (`w3wp.exe`), Java programs (`java.exe`) or service hosts (`svchost.exe`).

To follow several applications on the same host, declare the connector several times, each with its own identifier and filters.

## Account needed on the Windows host

The connector only reads four WMI classes of the `root\CIMv2` namespace: `Win32_OperatingSystem`, `Win32_Process`, `Win32_SessionProcess` and `Win32_LoggedOnUser`. An account that is not an administrator can list the processes, but Windows hides from it the command lines and the users of the processes of other accounts. A filter on the command line or the user then leaves these processes out, with no error. Use an administrator account when you need these filters.

## Limits

- Some system processes have no known user. They are reported by default, but a filter on the user or the domain excludes them.
- A process is identified by its PID. When a program restarts, it is reported as a new process, with a new history.
- A process that is not running is absent rather than reported as failed, so alert on missing data. When the application runs as a Windows service, [Windows - Services (WMI)](../WindowsService/WindowsService.md) reports explicitly that it is stopped.

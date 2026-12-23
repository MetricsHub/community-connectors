The **Windows - Services (WMI)** connector monitors the state of Windows services through WMI, with no agent on the host. It reports whether each service that you select is running, stopped, paused, or changing state: for example that SQL Server, the print spooler or your own application service was stopped.

## What is reported for each Windows service

- **State**: running, stopped, paused, start pending, stop pending, pause pending or continue pending. A service that stays in *start pending* or *stop pending* is often hung.
- **Identification**: display name, startup type (automatic, manual or disabled), logon account, and command line of the service.

A stopped service remains visible as stopped. Device drivers are not listed. The exit code and the resource usage of a service are not collected either: for its CPU and memory, use [Windows - Processes (WMI)](../WindowsProcess/WindowsProcess.md). *Running* is the opinion of Windows: it does not prove that the application answers.

## Select the Windows services to monitor

This connector is never activated automatically: add it to the resource, and set the `serviceNames` variable. By default, it reports every service of the system, including the many that Windows normally leaves stopped.

`serviceNames` is a case-insensitive regular expression, compared with the *service name*, not with the display name shown first in the Services console: `Spooler`, not *Print Spooler*. It matches any part of the name, so anchor it to be exact:

- `^(Spooler|W32Time|MSSQLSERVER)$` for these three services only
- `^MSSQL\$` for all the named instances of SQL Server

To find the names, run this command in PowerShell:

```powershell
Get-Service | Sort-Object DisplayName | Format-Table Name, DisplayName, Status
```

Windows creates [per-user services](https://learn.microsoft.com/en-us/windows/application-management/per-user-services-in-windows) at each logon, and deletes them when the user signs out. Their names end with an identifier that is specific to the logon, such as `CDPUserSvc_443f50`. Leave them out of the expression, or they appear and disappear with the sessions.

## Account needed to read the services

The connector reads `Win32_Service` in the `root\CIMv2` namespace. An administrator account sees all the services. By default, [Windows does not let other accounts list the services remotely](https://learn.microsoft.com/en-us/windows/win32/services/service-security-and-access-rights), even when they are allowed to use WMI.

To use an account that is not an administrator, grant it read access at two levels:

1. The Service Control Manager: `sc.exe sdshow scmanager` displays its security descriptor, and `sc.exe sdset scmanager` changes it. The account needs the rights to connect, to enumerate the services and to read.
2. Each service to monitor whose own descriptor does not let the account query its status and configuration: `sc.exe sdshow W32Time`, for example. Windows leaves such a service out of the list, with no error.

Save the current value first: `sdset` replaces the whole descriptor.

## Limits

An automatic service that is stopped is not always a problem: some start on a trigger, do their work and stop. The connector reports the state and the startup type, and does not decide which services should run. Alert on the services that you selected.

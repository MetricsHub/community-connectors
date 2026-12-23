The **Log Files** connector watches text log files on Linux, AIX, HP-UX, Solaris and Windows. At each collection, it reads the lines added since the previous one, and counts them as well as those that match a regular expression, such as `error|critical|fatal`. It also reports the size and the last modification of each file. MetricsHub reads the files over SSH or WinRM, or directly on its own machine.

The lines themselves are not stored or forwarded, only counted.

## What can you detect in a log file?

- **Errors**: the number of new lines that match your pattern, across all the files of the set
- **A burst or a silence**: the number of lines written
- **A file that grows too much**, or that has not been modified for hours, such as the log of a nightly backup
- **Missing files**: the number of files found

## Prepare the access to the files

| Host | Access |
| --- | --- |
| Linux and UNIX | SSH, with the SFTP subsystem enabled in `sshd_config` (it usually is) |
| Windows | WinRM, or the OpenSSH server of Windows. The WMI protocol cannot read files. |
| The machine that runs MetricsHub | The files are read with the account of the MetricsHub agent |

The account needs permission to read the files and to list their directory. Over WinRM, it must also be allowed to run PowerShell commands on the host. `sudo` is not used. On Linux, membership of a group such as `adm` often gives access to `/var/log`.

## Declare the files to watch

The connector is never activated automatically: add it to the resource under `additionalConnectors`, once for each set of files and pattern. If the resource has no `connectors` property, also set `connectors: ['#system', '#hardware']`, or the connectors detected automatically are no longer used.

- **`matchPath`** is required. Add the first rotated copy, as in `/opt/app/logs/app.log,/opt/app/logs/app.log.1`, so that the lines written just before a rotation are counted. Leave out the older and compressed copies.
- **`contentPattern`** counts a line once, even when it matches several times. Anchor it to the beginning of the line to count a stack trace as one error.
- **`excludePattern`** ignores harmless lines, such as `0 errors`.
- **`modifiedSince`**, for example `2d`, suits applications that create a new file each day. The old ones are then ignored.

Two patterns on the same files need two declarations. The size of each file is then reported twice.

## Limits

- The first collection starts at the end of the files: existing lines are not counted. The same happens when MetricsHub restarts, so the lines written while it was stopped are not counted.
- A file that cannot be read is skipped, and the others are still counted. If a counter stays at zero, check the permissions first.
- At most 5 MB of each file are read per collection. The rest is read at the next ones.
- The Windows Event Log is not made of text files: this connector cannot read it.

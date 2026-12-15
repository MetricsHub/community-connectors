keywords: listFiles source, files, log files, wildcards, modifiedSince, lastPoll, new files
description: Reference for the listFiles source, which lists the files that match path patterns, with their size and times.

# listFiles (Source)

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## When To Use

Use `listFiles` to know which files match one or more path patterns, with their size and times:

- the files to read with [readFile](./read-file.html), one entry of `executeForEachEntryOf` per file;
- one monitor instance per file (size, modification time);
- the number of files that match;
- the files modified since the previous poll (`modifiedSince: lastPoll`): new reports or dumps dropped in a folder.

`listFiles` runs no command on the host: MetricsHub reads the directories itself (see [Where Files Are Read](#where-files-are-read)).

## Syntax

```yaml
sources:
  logList:
    type: listFiles
    path: /opt/app/logs/*.log,/var/log/app/app.log
    recursive: false
    maxDepth: 5
    modifiedSince: 2d
```

## Properties

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `type` | Yes | None | `listFiles`. |
| `path` | Yes | None | One or more absolute path patterns: a YAML list, or a comma-separated string (a connector variable). `*` and `?` match within one segment, in any segment, directory or file name (`/var/log/*/app-*.log`); `**` is not supported. A pattern that ends with the delimiter (`/var/log/app/`, `C:\App\Logs\`) lists all the files of the directory. Windows paths start with a drive (`C:\`) or a UNC share (`\\server\share\`, whose server and share are always literal) and use `\`. A pattern that is not absolute is skipped, with a WARN. |
| `recursive` | No | `false` | `true` to also match the last segment of each pattern in the directories below, up to `maxDepth`. |
| `maxDepth` | No | `5` | With `recursive: true`, the depth of the deepest file: `1` for the files of the directory itself. |
| `modifiedSince` | No | None | Only the files modified since this duration before the poll (`30m`, `12h`, `2d`), measured on the clock of the host, with the clock offset that MetricsHub measures through its protocols. Until it is measured (the first poll), or when no protocol reads the time of the host, the limit is on the clock of MetricsHub: leave a generous margin (`2d` rather than `1h`). Or `lastPoll`: only the files modified since the previous poll of the source (see [Files Modified Since the Last Poll](#files-modified-since-the-last-poll)). `""` and `0` mean all the files, so that a connector variable can leave it unset. |
| `executeForEachEntryOf` | No | None | Fan-out execution context (see [executeForEachEntryOf](./index.html#fan-out-with-executeforeachentryof)). |
| `computes` | No | `[]` | Post-processing computes. |
| `forceSerialization` | No | `false` | Serialize execution via a per-connector, per-host lock (see the Sources overview). Default `false`. |
| `continueOnFailure` | No | `false` | `true` to go on with the empty result of the source when it fails, instead of stopping the job or the tool (see [continueOnFailure](./index.html#continueonfailure)). |
| `keyColumns` | No | None | The column numbers, 1-based, that key the table of the source: its name in AWK is then a map of its rows by these columns (see [keyColumns](./index.html#keycolumns)). |

## Result

A table, one row per regular file, sorted by path. The columns come in this order, and new columns will only ever be appended:

| Column | Name | Value |
| --- | --- | --- |
| `$1` | path | The path, in the form of the host (`/var/log/app.log`, `C:\App\Logs\app.log`, `\\server\share\app.log`) |
| `$2` | name | The file name |
| `$3` | size | The size, in bytes |
| `$4` | lastModified | The last modification time, in seconds since the epoch |
| `$5` | lastAccessed | The last access time, in seconds since the epoch (many systems update it lazily, or never) |
| `$6` | creationTime | The creation time, in seconds since the epoch. Empty over SSH (SFTP does not give it) and on a Linux localhost |
| `$7` | readOnly | `true` or `false` |

An empty cell is an unknown value.

- **Regular files only.** Directories and devices are not listed.
- **Links.** Links, junctions and other reparse points to directories are never descended into, so a loop of links cannot run forever. Only a literal directory of the pattern is followed; through WinRM, only the directories before its first wildcard (`logs` in `C:\Apps\*\logs\*.log` is not followed when it is a junction).
- **No duplicate.** A file that several patterns match is listed once. On Windows, paths are compared case-insensitively.
- **No file is not an error.** A pattern that matches nothing, a directory that does not exist or cannot be read, gives no row. The source fails only when the host cannot be reached.

## Files Modified Since the Last Poll

With `modifiedSince: lastPoll`, each poll lists only the files modified since the previous one:

- **The first poll lists nothing.** It lists the files to find the highest modification time, the *mark*, like a [readFile](./read-file.html) source with `log: true` starts at the end of each file. A directory empty at the first poll has no mark: the next poll lists all its files.
- **Then the files modified since the mark.** The mark is the highest modification time listed, on the clock of the host: a clock skew between MetricsHub and the host hides no file. Each poll lists the files modified at or after the mark, less the duration of the listing that set it (at least one second), so that a file written in a directory already walked during a slow listing is not missed. A file is not listed again while its modification time and size stay the same: modification times have a resolution of one second, and a file written again within the same second with the same size is not listed again.
- **Not an inventory.** The source is incremental, like `eventLog` or `readFile` with `log: true`: a job that reads it never removes its instances (see [When Instances Are Removed](../monitors-and-jobs.html#when-instances-are-removed)). Use it to count the new files of each poll, or to read them with `readFile` (`executeForEachEntryOf`), not for one instance per file.
- **A file moved or copied in may keep its modification time.** A file moved into the directory (`mv`, `move`), copied with its times (`cp -p`, `scp -p`, an archive extracted), or copied on Windows (Explorer, `copy`, `Copy-Item` and `robocopy` keep the modification time of the source), is listed only if that time is at or after the mark.
- **The mark never passes the time of the host.** It stops at the time of the host when the job starts, so a file modified in the future hides no file written after it.
- **A directory that cannot be read has no file.** The files modified in it while it could not be read are not listed later if another directory of the same patterns moved the mark past them.
- **No file is lost to a skipped run.** When the job stops before its mapping (a source fails, the job is interrupted), the mark goes back, and the next poll lists the same files again.
- **Each entry has its own mark.** With `executeForEachEntryOf`, each set of patterns (one directory per entry, for instance) has its own mark. An entry that appears after the first poll of the source lists the files modified since the previous poll, less one poll interval, on the clock of the host.
- **In memory.** The marks are kept when the configuration is reloaded without changing the hostname or the protocols of the host, and lost when MetricsHub restarts: its first poll lists nothing again.

The `listFiles` tool of a protocol (see the AI Agent Integration of MetricsHub) has no previous poll: it refuses `lastPoll`.

## Where Files Are Read

The same source runs on every host, through the protocol of the host:

| Host | How MetricsHub reads its files | Requirements |
| --- | --- | --- |
| The host of MetricsHub itself (localhost) | Directly, whatever the protocols configured for the host (even WMI only) | The account of the MetricsHub service can read the files |
| A host reached through SSH | The SFTP subsystem of the SSH connection: no command runs on the host | The SFTP subsystem enabled (the default of OpenSSH on Linux, UNIX and Windows) |
| A Windows host reached through WinRM | PowerShell | PowerShell 2.0 or higher, in the `FullLanguage` mode |

WMI does not read files: on a Windows host configured with WMI only, the source fails with an error that says so.

One connection is opened for a run of the source, and shared by all its `executeForEachEntryOf` entries.

## Recommended Pattern

- Match the live files (`app.log`) and, for the files read with `readFile` and `log: true`, the first rotated copy (`app.log.1`), so that the lines written just before a rotation are read (see [Rotation](./read-file.html#rotation)). Never the older copies (`app.log.2`) nor the compressed ones (`*.gz`).
- Narrow the patterns with literal directories: `/opt/app/logs/*.log` lists one directory, `/opt/*/logs/*.log` lists every directory of `/opt`.
- Use `modifiedSince` for dated files (`app-2026-12-05.log`): the files of the past days drop out of the list. Keep it generous (`2d`): before its clock offset is measured, a host clock that differs shifts it.
- Put the list in `beforeAll` when several monitors read it: the files are listed once per poll.

## Common Mistakes

- A relative path, or a Windows path with `/`: the pattern is skipped.
- `recursive: true` on a wide directory (`/`, `C:\`): every directory below is walked, up to `maxDepth`.
- A monitor instance per file built from a job that also reads a [readFile](./read-file.html) source with `log: true`: that job never removes the instances of the files that are gone (see [When Instances Are Removed](../monitors-and-jobs.html#when-instances-are-removed)). Map the instances from `listFiles` alone.
- One monitor instance per file built from `modifiedSince: lastPoll`: the listing only gives the files modified since the previous poll, and the instances of the files that stopped changing are never removed. Use a duration (`modifiedSince: 2d`) for an inventory.
- Expecting the instances to go when no file matches any more: a job that maps no instance removes none (see [When Instances Are Removed](../monitors-and-jobs.html#when-instances-are-removed)), so the last instances stay, no longer updated, until a file matches again.

## Examples

One instance per file, with its size and modification time:

```yaml
monitors:
  file:
    simple:
      sources:
        files:
          type: listFiles
          path: /opt/app/logs/*.log
      mapping:
        forEachRowOf: ${source::files}
        attributes:
          id: = $1
          system.file.path: = $1
          system.file.name: = $2
        metrics:
          system.file.size: = $3
          system.file.mtime: = $4
```

The number of files dropped in a folder since the previous poll:

```yaml
monitors:
  folder:
    simple:
      sources:
        newFiles:
          type: listFiles
          path: /data/inbox/*.csv
          modifiedSince: lastPoll
      mapping:
        attributes:
          id: inbox
        metrics:
          app.inbox.files.received: = length(newFiles)
```

Community connector: [LogFiles](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/system/LogFiles/LogFiles.yaml).

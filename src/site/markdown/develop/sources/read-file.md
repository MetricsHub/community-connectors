keywords: readFile source, log files, tail, rotation, encoding, UTF-16
description: Reference for the readFile source, which reads the text of a file, or only the lines appended to a log since the previous poll.

# readFile (Source)

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## When To Use

Use `readFile` to read the text of one file:

- with `log: true`, the complete lines appended to a log file since the previous poll, to count errors or other events;
- with `log: false` (the default), the whole file, or its end, to parse a small file that the application rewrites (a status file, a configuration file).

To read several files, list them with [listFiles](./list-files.html), and read each with `executeForEachEntryOf` (see [Examples](#examples)). `readFile` runs no command on the host: MetricsHub reads the file itself, on the host of MetricsHub, through SSH (SFTP) or through WinRM (see [Where Files Are Read](./list-files.html#where-files-are-read)).

## Syntax

```yaml
sources:
  newLines:
    type: readFile
    path: /opt/app/logs/app.log
    log: true
    encoding: auto
    maxSize: 5MB
```

## Properties

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `type` | Yes | None | `readFile`. |
| `path` | Yes | None | The absolute path of one file, never a pattern (`*` and `?` are part of the name). With `executeForEachEntryOf` over a [listFiles](./list-files.html) table: `$1`. Windows paths use `\` (`C:\App\Logs\app.log`). A path that is not absolute makes the source fail. |
| `log` | No | `false` | `true`: only the complete lines appended since the previous poll (see [Log Files](#log-files)). `false`: the whole file, at most its last `maxSize` bytes. |
| `encoding` | No | `auto` | `auto` reads the byte order mark at the start of the file: UTF-8, UTF-16LE or UTF-16BE, and UTF-8 without one. Otherwise the name of a Java charset: `ISO-8859-1`, `windows-1252`, `UTF-16` (the byte order mark, big-endian without). A charset that Java does not know makes the source fail. Invalid bytes are replaced with `�`. |
| `maxSize` | No | `5MB` | The most bytes read from the file by one poll, with its unit: `100b`, `512KB`, `5MB`, `1GB` (`1KB` is 1,024 bytes, `1MB` is 1,048,576 bytes). A plain number is in megabytes: `5` is `5MB`, never 5 bytes. `unlimited` or `-1` for no limit. `0` and `""` mean the default. |
| `executeForEachEntryOf` | No | None | Fan-out execution context (see [executeForEachEntryOf](./index.html#fan-out-with-executeforeachentryof)). |
| `computes` | No | `[]` | Post-processing computes. |
| `forceSerialization` | No | `false` | Serialize execution via a per-connector, per-host lock (see the Sources overview). Default `false`. |
| `continueOnFailure` | No | `false` | `true` to go on with the empty result of the source when it fails, instead of stopping the job or the tool (see [continueOnFailure](./index.html#continueonfailure)). |
| `keyColumns` | No | None | The column numbers, 1-based, that key the table of the source: its name in AWK is then a map of its rows by these columns (see [keyColumns](./index.html#keycolumns)). |

## Result

A text, with LF line endings (a CRLF becomes LF). Convert it with an [awk](../computes/awk.html) compute (`output: table`) or a [toTable](../computes/to-table.html) where a table is read.

- A file that does not exist gives an empty text, not a failure. The source fails when the host cannot be reached, with a wrong `path` or `encoding`, or when the file exists but cannot be read (access denied, locked by its writer, a directory: `<path> is a directory` over SSH, whatever the SFTP server). With `executeForEachEntryOf`, one such file fails the whole source, unless the source has `continueOnFailure: true`: then that file is skipped and the others are returned.
- The NUL characters at the end of the data are dropped (a log file preallocated with zeros ends where its text ends).
- With `log: false`, a file larger than `maxSize` gives its last `maxSize` bytes, from the first line that starts in them: no partial line.

## Log Files

With `log: true`, MetricsHub keeps a cursor for each file of the source: the offset after the last line it returned. Each poll returns the complete lines written since, and moves the cursor after them.

### First Poll

- The first poll of the source starts each file at its end: it returns nothing, and the next polls return the new lines. The existing content of a log is never read as if it were new.
- A file that the first poll could not read (access denied, host unreachable) starts at its end at the first poll that reads it, as if it had been read by the first poll.
- A file found by a later poll (a new log, a file that `listFiles` returns for the first time) is read from its start when it was created after the previous poll, so that the first lines of a new log are not lost: `maxSize` bytes at this poll, the rest at the next ones. The creation time is known on Windows (through WinRM and on a Windows localhost). It comes from the clock of the host, and is compared with the polls on that clock, with the clock offset that MetricsHub measures through the protocols of the host. A file created up to one poll interval before the previous poll still counts as created after it, so that a host whose clock offset is not measured yet does not lose the first lines of a new file. Otherwise the file is read from its last `maxSize` bytes, from the first line that starts in them. This holds for an old file that the source never read since MetricsHub started, and that `listFiles` returns for the first time (a wider pattern after a reload, an old file written again past `modifiedSince`): the matching lines of these bytes count as new.

### Complete Lines

- Only complete lines are returned: a last line without its line feed waits for the next poll. A line is never cut in two, nor counted twice.
- Lines are found on the characters of the encoding, so a character is never split between two polls, also in UTF-16.
- A poll reads at most `maxSize` bytes per file. A file that grows faster is read over several polls, from where the previous one stopped: nothing is skipped. A line longer than `maxSize` is returned in pieces of `maxSize` bytes.

### Rotation

MetricsHub keeps the last 64 bytes before the cursor, and compares them with the file at each poll. The file is **replaced** when it is smaller than the cursor, or when these bytes differ:

- **Renamed** (logrotate's default, log4j and logback rolling): the file that now has the old content (`app.log.1`) takes over the cursor of the old name, if the source lists it, and goes on from there; the new `app.log` is read from its start. No line is lost or counted twice.
- **Truncated** (`copytruncate`, an application that empties its log): the file is read from its start. The copy (`app.log.1`), if the source lists it, takes over the cursor like a renamed file.

When the replaced file had bytes not read yet, an INFO message in the log tells how many: they are read in the same poll through the renamed file or the copy, if the source lists it.

A rotated copy that no pattern matches is no longer read: the lines written to `app.log` between the last poll and the rename are lost. List the first rotated copy too (`/var/log/app.log,/var/log/app.log.1`) when they matter, never the older copies (`app.log.2`) nor the compressed ones (`*.gz`), which are binary.

### Cursors

- The cursors are kept in memory: after a restart of MetricsHub, the first poll starts each file at its end again. They are kept when the configuration of the resource is reloaded, as long as the host, the connector and the source are the same.
- A poll whose job fails is rolled back: its cursors are put back, and the next poll reads the same lines again.
- The cursor of a file that is gone is dropped 24 hours after the last poll that found it.

### Incremental Source

A `readFile` source with `log: true` is incremental, like [eventLog](./event-log.html) and [ipmiSel](./ipmi-sel.html):

- An empty result is normal (nothing was written): the source is not retried, and its empty result is logged at debug level, not as a WARN.
- A `discovery` or `simple` job that reads it, directly or through `${source::...}` references, never removes its instances: the source returns only what is new, so a missing row does not mean a missing entity (see [When Instances Are Removed](../monitors-and-jobs.html#when-instances-are-removed)). Build the instances of the files from [listFiles](./list-files.html) in another job, and count the lines on one instance (see [Examples](#examples)).

## Recommended Pattern

- Read the files that [listFiles](./list-files.html) returns, with `executeForEachEntryOf` and `concatMethod: list`: the texts of the files are joined, and the computes run once on all of them. Set `continueOnFailure: true` on the `readFile` source: one file that cannot be read (access denied, locked) must not stop the count of the others. That file is skipped and its cursor does not move. The source then counts as not answered, which costs nothing: a job that reads `log: true` never removes its instances. Keep the `listFiles` source of the job without `continueOnFailure`, so that a failed listing (host unreachable) stops the job instead of reporting `0` files. When the list comes from `beforeAll`, copy it into a source of the job (`type: copy`, without `continueOnFailure`) and read the copy: a source that reads a failed source fails too, and stops the job.
- Count with an [awk](../computes/awk.html) compute whose `END` block prints the totals, so that a poll without any new line still gives `0`. Map the counts with `accumulate()`, which turns the counts of each poll into counters. Make the compute [`persistent`](../computes/awk.html#persistent-variables) only when it needs what the previous polls read: the entries already seen, for instance.
- Pass the regular expressions to the script through its `variables`, never in its text: a `/`, a `"` or a `\` in the expression would break the script.
- Leave `encoding: auto`: UTF-8 and the UTF-16 logs of Windows (with their byte order mark) need nothing more.

## Common Mistakes

- `log: true` on a file that the application rewrites from its start at each update: each rewrite is a replacement, read whole. Use `log: false`.
- Instances of files mapped in the job that reads `log: true`: they are never removed.
- Expecting the first poll to count the existing lines: it starts at the end of each file.
- Computes that expect the lines of each file apart: with `executeForEachEntryOf`, the computes run once, on the joined texts of all the files, and cannot tell which file a line comes from.

## Examples

Count the new lines and the error lines of all the logs of a directory, on one instance:

```yaml
monitors:
  log_files:
    simple:
      sources:
        files:
          type: listFiles
          path: /opt/app/logs/*.log
        # The new lines of each file, then lineCount;errorCount;fileCount
        newLines:
          type: readFile
          path: $1
          log: true
          continueOnFailure: true
          executeForEachEntryOf:
            source: ${source::files}
            concatMethod: list
          computes:
          - type: awk
            output: table
            variables:
              pattern: 'error|fatal'
              files: ${source::files}
            script: |
              BEGIN { IGNORECASE = 1 }
              { lineCount++ }
              $0 ~ pattern { errorCount++ }
              END { print lineCount + 0, errorCount + 0, length(files) }
      mapping:
        forEachRowOf: ${source::newLines}
        attributes:
          # Constant: this job never removes instances, so an id built from the paths would leave the old instance
          # behind when the paths change
          id: log_files
          system.file.path: /opt/app/logs/*.log
        metrics:
          system.file.lines: = accumulate($1)
          system.file.keywords: = accumulate($2)
          system.files: = $3
```

Parse a small status file, read whole at each poll:

```yaml
sources:
  status:
    type: readFile
    path: /var/run/app/status.txt
    computes:
    - type: awk
      output: table
      script: |
        BEGIN { FS = "=" }
        $1 == "state" { print $2 }
```

Community connector: [LogFiles](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/system/LogFiles/LogFiles.yaml), which counts the lines of any set of log files on any system, with `contentPattern`, `excludePattern` and `modifiedSince` as connector variables.

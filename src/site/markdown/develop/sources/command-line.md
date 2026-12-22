keywords: commandLine source, os commands, source parsing
description: Full reference for the commandLine source with parsing, filtering, and fan-out patterns.

# commandLine (Source)

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## When To Use

Use `commandLine` when the target data is easiest to obtain from a command line, shell script, or batch. When relying on command lines, the connector requires the user to configure a protocol in MetricsHub that supports remote command line execution, like SSH or WMI and WinRM for Windows systems.

It is often preferred to use actual APIs, like REST APIs or SNMP, to extract metrics from a system. But command line utilities remain a strong source of data, especially on Linux-based systems.

The specified command line is executed on the monitored host (typically a remote system) through the protocol configured by the user in MetricsHub, unless the `executeLocally` property is set to `true`.

The output of the command is captured as text and refined with a few extraction properties, like `keep`, `separators`, and `selectColumns` (see below descriptions): the selected columns of each line are joined with `;`. The result is text, so a text compute such as `awk` reads it directly. Where it is read as a table (by a table compute, the `mapping`, ...), write a [toTable](../computes/to-table.html) in `computes`, which splits each line on `;`: MetricsHub inserts none, and a text read as a table is rejected when the connector loads (see the [content types](../computes/index.html#content-types)).

## Syntax

```yaml
sources:
  cpuInfo:
    type: commandLine
    commandLine: cat /proc/stat
    keep: ^cpu[0-9] # Keep only lines that start with cpuN
    selectColumns: [ 1, 2, 3, 4, 5, 6 ] # Keep the columns from 1 to 6 (default separator: blank spaces)
    computes:
    - type: toTable
    - type: awk
      output: table
      script: '{ sub("cpu", "", $1); print $1, $2 / 100, $3 / 100, $4 / 100, $5 / 100, $6 / 100 }'
```

## Properties

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `type` | Yes | None | `commandLine`. |
| `commandLine` | Yes | None | Command to execute. |
| `timeout` | No | Connector/runtime default | Command timeout in seconds. |
| `executeLocally` | No | `false` | Run on local agent instead of remote target. |
| `beginAtLineNumber` | No | None | Number of lines to skip at the beginning of the output: `1` drops a header line. |
| `endAtLineNumber` | No | None | Number of lines to drop at the end of the output. |
| `keep` | No | None | Case-insensitive [Java regular expression](../references-and-expressions.html#regular-expressions); only the lines in which it is found are kept. Start it with `(?-i)` to make it case-sensitive. |
| `exclude` | No | None | Case-insensitive [Java regular expression](../references-and-expressions.html#regular-expressions); the lines in which it is found are dropped. Start it with `(?-i)` to make it case-sensitive. |
| `separators` | No | whitespace/tab | Input split regex used before `selectColumns`. |
| `selectColumns` | No | None | YAML list of column numbers and ranges, e.g. `[ 1, 2, 4-6, 8- ]` (`8-` means from column 8 to the last one). |
| `executeForEachEntryOf` | No | None | Run once per row of another source table. |
| `computes` | No | `[]` | Post-processing pipeline. |
| `forceSerialization` | No | `false` | Serialize execution via a per-connector, per-host lock (see the Sources overview). Default `false`. |
| `continueOnFailure` | No | `false` | `true` to go on with the empty result of the source when it fails, instead of stopping the job or the tool (see [continueOnFailure](./index.html#continueonfailure)). |
| `keyColumns` | No | None | The column numbers, 1-based, that key the table of the source: its name in AWK is then a map of its rows by these columns (see [keyColumns](./index.html#keycolumns)). |

## Recommended Pattern

- Return the smallest possible dataset from the command.
- Turn the output into a table early: `selectColumns` followed by a `toTable`, or an `awk` compute with `output: table`.
- Use `executeForEachEntryOf` for controlled fan-out instead of huge one-shot scripts.
- Keep command portability in mind (`bash` vs `PowerShell` differences).

## Common Mistakes

- Parsing human-readable command output that changes by locale.
- Missing timeout on long-running commands.
- Relying on column positions that are not stable across OS versions.
- Splitting with weak separators and then compensating with fragile AWK.

## Community Examples

- [Linux](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/system/Linux/Linux.yaml)
- [DiskPart](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/DiskPart/DiskPart.yaml)

keywords: commandLine source, os commands, source parsing
description: Full reference for the commandLine source with parsing, filtering, and fan-out patterns.

# commandLine (Source)

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## When To Use

Use `commandLine` when the target data is easiest to obtain from a command line, shell script, or batch. When relying on command lines, the connector requires the user to configure a protocol in MetricsHub that runs commands: see [Where the Command Runs](#where-the-command-runs).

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
| `executeLocally` | No | `false` | Run on the machine running MetricsHub instead of the monitored host. The user must configure `localCommand`: see [Commands with executeLocally](#commands-with-executelocally). |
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

## Where the Command Runs

The protocols that the user configures for the resource decide who runs its commands:

| Monitored resource | Default | With `executeLocally: true` |
| --- | --- | --- |
| Remote Windows host | On the host, through `winrm`, otherwise `wmi`, otherwise `ssh` | On the machine running MetricsHub, with `localCommand` |
| Other remote host | On the host, through `ssh` | On the machine running MetricsHub, with `localCommand` |
| The machine running MetricsHub (localhost) | On this machine, as the user of the MetricsHub agent, with `localCommand`, `ssh` or `wmi`. With `winrm` and neither `localCommand` nor `ssh`: through WinRM, as the user configured in `winrm` | On this machine, as the user of the MetricsHub agent, with `localCommand`, `ssh`, `wmi` or `winrm` |

- `localCommand` never runs a command on a remote host: a remote resource with `localCommand` only runs the commands with `executeLocally: true`, and the others fail.
- Without any of these protocols, no command runs, even on localhost: automatic detection does not test the connectors that collect with `commandLine` sources only.

### Commands with executeLocally

`executeLocally: true` is for a utility installed on the machine running MetricsHub, which connects to the monitored system itself. Tell the users of the connector, in its [documentation](../documentation.html), to install this utility there and to add `localCommand` to the protocols of the resource, with the account of the monitored system if the command needs one:

```yaml
resources:
  my-array:
    attributes:
      host.name: my-array
      host.type: storage
    protocols:
      localCommand:
        username: monitoring
        password: encryptedPassword
```

- `username` and `password` are the values of `${USERNAME}` and `${PASSWORD}` in the command line. The command itself runs as the user of the MetricsHub agent.
- `${HOSTNAME}` is the `hostname` of `localCommand` if it is set, otherwise the hostname of the resource.
- When `localCommand` has no `username` and the resource also has `ssh`, the three values come from `ssh`. They always come from the same protocol.

> [!IMPORTANT]
> `localCommand` is the name of `osCommand` since MetricsHub 4.0.00, where it also has a `username` and a `password`. A remote resource with `ssh` and without `localCommand` still runs these commands in 4.0.00, with the credentials of `ssh` and a warning in the log. MetricsHub 5.0.00 will require `localCommand`.

## Recommended Pattern

- Return the smallest possible dataset from the command.
- Turn the output into a table early: `selectColumns` followed by a `toTable`, or an `awk` compute with `output: table`.
- Use `executeForEachEntryOf` for controlled fan-out instead of huge one-shot scripts.
- Keep command portability in mind (`bash` vs `PowerShell` differences).

## Common Mistakes

- Parsing human-readable command output that changes by locale.
- Missing timeout on long-running commands.
- Using `executeLocally: true` without telling the users to configure `localCommand`.
- Relying on column positions that are not stable across OS versions.
- Splitting with weak separators and then compensating with fragile AWK.

## Community Examples

- [Linux](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/system/Linux/Linux.yaml)
- [DiskPart](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/DiskPart/DiskPart.yaml)

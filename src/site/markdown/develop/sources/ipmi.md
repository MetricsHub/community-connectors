keywords: ipmi source, sensors, hardware monitoring
description: Reference for IPMI source usage and normalization patterns.

# ipmi (Source)

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## When To Use

Use `ipmi` when metrics are exposed through IPMI sensor outputs and your target platform supports IPMI collection.

This source usually feeds AWK/compute normalization steps before mapping.

## Syntax

```yaml
sources:
  sensorDump:
    type: ipmi
    forceSerialization: true
    computes:
    - type: awk
      script: ${file::../interpret_sensors.awk}
      output: table
```

## Properties

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `type` | Yes | None | `ipmi`. |
| `computes` | No | `[]` | Post-processing pipeline, typically required for shaping. |
| `forceSerialization` | No | `true` | Always on: the IPMI requests of a connector to a host are serialized whatever the value, since a BMC accepts few simultaneous sessions. |
| `continueOnFailure` | No | `false` | `true` to go on with the empty result of the source when it fails, instead of stopping the job or the tool (see [continueOnFailure](./index.html#continueonfailure)). |
| `keyColumns` | No | None | The column numbers, 1-based, that key the table of the source: its name in AWK is then a map of its rows by these columns (see [keyColumns](./index.html#keycolumns)). |
| `executeForEachEntryOf` | No | None | Fan-out context when needed. |

## Recommended Pattern

- Turn the IPMI output into a table quickly, with an `awk` compute that declares `output: table`.
- Branch with `copy` for multiple monitor views (status, thresholds, counters).
- Keep translation logic in reusable translation tables.

## Common Mistakes

- Mapping raw IPMI output without normalization.
- Mixing discrete and numeric sensors in one unstable table shape.
- Running redundant IPMI calls instead of reusing one source table.

## Community Examples

- [IpmiTool](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/ipmi/IpmiOverLan/IpmiTool.yaml)
- [LinuxIpmiTool](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/ipmi/LinuxIpmiTool/LinuxIpmiTool.yaml)
- [WmiIpmi](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/ipmi/WmiIpmi/WmiIpmi.yaml)

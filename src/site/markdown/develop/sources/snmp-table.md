keywords: snmpTable source, snmp index table, selectColumns
description: Reference for snmpTable source and table-first design patterns.

# snmpTable (Source)

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## When To Use

Use `snmpTable` for indexed SNMP data. It is usually more efficient than issuing many `snmpGet` calls.

## Syntax

```yaml
sources:
  batteryInfo:
    type: snmpTable
    oid: 1.3.6.1.2.1.33.1.2.3
    selectColumns: [ ID, 1, 2, 3, 4 ]
```

## Properties

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `type` | Yes | None | `snmpTable`. |
| `oid` | Yes | None | Base table OID to walk. |
| `selectColumns` | Yes | None | YAML list of the columns to keep, e.g. `[ ID, 1, 3 ]` (`ID` is the index of the row). It cannot be empty. |
| `executeForEachEntryOf` | No | None | Fan-out execution context. |
| `computes` | No | `[]` | Post-processing pipeline. |
| `forceSerialization` | No | `false` | Serialize execution via a per-connector, per-host lock (see the Sources overview). Default `false`. |
| `continueOnFailure` | No | `false` | `true` to go on with the empty result of the source when it fails, instead of stopping the job or the tool (see [continueOnFailure](./index.html#continueonfailure)). |
| `keyColumns` | No | None | The column numbers, 1-based, that key the table of the source: its name in AWK is then a map of its rows by these columns (see [keyColumns](./index.html#keycolumns)). |

## Recommended Pattern

- Start with one `snmpTable` and shape downstream with computes.
- Preserve stable join keys (`ID` or explicit index columns).
- Use `tableJoin` to enrich with complementary tables, or key them with [`keyColumns`](./index.html#keycolumns) and read them from the mapping (`= serials[$1]`).

## Common Mistakes

- Dropping index columns too early.
- Joining on translated labels instead of stable IDs.
- Overusing scalar `snmpGet` where one table walk is enough.

## Community Examples

- [GenericUPS](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/GenericUPS/GenericUPS.yaml)
- [GenericSwitchEnclosure](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/GenericSwitchEnclosure/GenericSwitchEnclosure.yaml)
- [MIB2-header](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/MIB2-header/MIB2-header.yaml)

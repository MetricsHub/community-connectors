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
| `forEach` | No | None | Run once per entry of an object, or per row of a table, with `${= ... }` expressions in the fields (see [forEach](../objects.html#run-a-source-for-each-entry-foreach)). |
| `computes` | No | `[]` | Post-processing pipeline. |
| `forceSerialization` | No | `false` | Serialize execution via a per-connector, per-host lock (see the Sources overview). Default `false`. |
| `continueOnFailure` | No | `false` | `true` to go on with the empty result of the source when it fails, instead of stopping the job or the tool (see [continueOnFailure](./index.html#continueonfailure)). |

## Recommended Pattern

- Start with one `snmpTable` and shape downstream with computes.
- Preserve stable join keys (`ID` or explicit index columns).
- Use `tableJoin` to enrich with complementary tables, or key them with [`toMap`](../computes/to-map.html) and read them from the mapping (`= serials[$1]`).

## Common Mistakes

- Dropping index columns too early.
- Joining on translated labels instead of stable IDs.
- Overusing scalar `snmpGet` where one table walk is enough.

## Community Examples

- [GenericUPS](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/GenericUPS/GenericUPS.yaml)
- [GenericSwitchEnclosure](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/GenericSwitchEnclosure/GenericSwitchEnclosure.yaml)
- [MIB2-header](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/MIB2-header/MIB2-header.yaml)

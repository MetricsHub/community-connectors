keywords: toMap, compute, keyColumns, key, map, object, lookup, join, AWK
description: The toMap compute indexes the rows of a table, or the entries of an object, by key, so that a mapping or a script reads them as status["Uptime"].

# toMap (Compute)

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## When To Use

Use `toMap` to read values by key instead of by position:

- a source that lists named values, one per row (`SHOW GLOBAL STATUS`, `key=value` lines): `= status["Uptime"]`, see [Read Named Values by Name](../design-principles.html#10-read-named-values-by-name);
- a source that completes the rows or the entries of another, without a [`tableJoin`](../sources/table-join.html): `= serials[$1]`, `= serials[disk["id"]]`, see [A Keyed Source Read from the Rows](../mapping-metrics-semconv.html#a-keyed-source-read-from-the-rows).

Its result is an [object](../objects.html), a map of the rows or the entries by their key.

## Syntax

On a table, `keyColumns` gives the columns of the key:

```yaml
sources:
  status:
    # Variable_name;Value, one row per status variable: Uptime;86400
    type: sql
    query: SHOW GLOBAL STATUS
    computes:
    - type: toMap
      keyColumns: [ 1 ]
```

On an object, `key` is the expression of the key of each entry:

```yaml
sources:
  enclosures:
    type: http
    path: /api/enclosures
    output: object
    computes:
    - type: toMap
      entries: /members
      key: = entry["uri"]
```

## Properties

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `type` | Yes | None | `toMap`. |
| `keyColumns` | On a table | None | The numbers of the columns of the key, 1-based. |
| `key` | On an object | None | The key of an entry: an AWK expression, which reads the entry as `entry`, and also `entryKey`, `entryPath` and `parents`. |
| `entries` | No | The root | On an object, [the path of the entries](../objects.html#the-path-of-the-entries-entries). |

`toMap` takes either `keyColumns`, or `key` with an optional `entries`. Anything else does not load.

## The Key and the Value

**On a table:**

- The key is the cells of the key columns, in the order of `keyColumns`, joined with `SUBSEP`, as AWK joins the subscripts of `name[k1, k2]`: `stats["master", "CACHE_SIZE"]` with `keyColumns: [ 1, 2 ]`.
- The value is the cell of the other column when the table has exactly one (the widest row gives the number of columns): with the rows `Uptime;86400`, `status["Uptime"]` is `86400`. Otherwise it is the row, indexed from 0, key columns included: with the rows `disk1;SSD;500`, `disks["disk1"][1]` is `SSD`.
- A row that lacks one of the key columns is left out. An empty key cell is a key (`""`).

**On an object:**

- The value is the entry: `enclosures["/api/enclosures/1"]["name"]`.
- An entry whose key is missing or `null` is left out, with one `WARN` for the source.

**In both cases:**

- Of two rows or entries with the same key, the last one wins.
- The key is exact: `Disk0` does not find `DISK0`. A `tableJoin` matches keys whatever their case, and keeps the first row of a key.

## Recommended Pattern

- End the source with `toMap`: no compute that works on a table can follow it.
- When the same source is also read as a table (by `forEachRowOf`, a `tableJoin`, a `tableUnion`), keep it as it is, and make the map in a [`copy`](../sources/copy.html):

  ```yaml
  disksById:
    type: copy
    from: ${source::disks}
    computes:
    - type: toMap
      keyColumns: [ 1 ]
  ```

- Test an optional key with `in` before reading it, see [Keyed Sources](../references-and-expressions.html#keyed-sources).

## Common Mistakes

- Reading the source as a table after `toMap`: `forEachRowOf`, a join or a union of an object does not load (`OBJECT_FEEDS_TABLE`).
- `keyColumns` on an object, or `key` on a table: the connector does not load (`OBJECT_FEEDS_TABLE`, `OBJECT_EXPECTED`).
- Reading `status[0][1]`: the key replaces the row number.

keywords: design principles, best practices, connector quality, performance
description: Practical design principles for writing efficient, robust, and maintainable MetricsHub connectors.

# Design Principles

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

This page defines the default engineering bar for connector contributions.

## 1. Determinism Over Cleverness

A connector should behave predictably across runs and environments.

- Use stable IDs, not display labels, for `attributes.id`.
- Keep detection based on deterministic signatures.
- Avoid brittle regexes tied to formatting noise.

## 2. Cost-Aware Detection

Detection should be ordered from cheapest to most expensive.

- cheap protocol/table existence check first
- authenticated/product-specific check next
- expensive data pulls last (if needed at all)

For HTTP detection, prefer status checks when body parsing is unnecessary.

## 3. Reuse Data, Do Not Re-fetch

Use source composition to minimize remote calls:

- `beforeAll` for login/bootstrap/shared data
- `copy` for branching
- `tableJoin` and `tableUnion` for composition, `textUnion` to parse several command outputs together
- [objects](objects.html) for JSON and XML: one `http` source with `output: object`, that the mapping of each monitor reads, and [`forEach`](objects.html#run-a-source-for-each-entry-foreach) to request each of its entries
- [`toMap`](computes/to-map.html) to read a source by key from the mapping: `= status["Uptime"]`, `= serials[$1]`
- `internalDbQuery` for dedup/aggregation when joins alone are not enough

## 4. Normalize Early

Perform status and unit normalization before mapping:

- `translate` for status/code dictionaries
- `convert` for format conversions
- `divide` / `multiply` for units
- `keepOnlyMatchingLines` / `excludeMatchingLines` early to reduce volume
- one `awk` compute with `output: table` when a source needs two or more consecutive computes that AWK expresses directly (column edits, arithmetic): a line filter, a `translate`, `arrayTranslate` or `perBitTranslation` stays a compute and ends the run, and the script does the math directly, a value the device does not report counting as 0 (see [Awk Or Computes](computes/index.html#awk-or-computes))

## 5. Make Mapping Boring

Good mapping is mostly straightforward column assignment.

```yaml
mapping:
  forEachRowOf: ${source::sensors}
  attributes:
    id: = $1
    name: = $2
  metrics:
    hw.status{hw.type="fan"}: = $3
    hw.fan.speed: = $4
```

The members of an [object](objects.html) are read by name: `= disk["Status"]["Health"]`.

If mapping is doing heavy parsing, push that logic back into computes.

## 6. Prefer Modern Connector Style

For new or heavily revised connectors:

- name every source after what it holds, never `source(1)` (see [Source Names](#source-names))
- prefer `simple` jobs when two-phase behavior is not required
- prefer canonical type names (`commandLine`, `json2Table`, `xml2Csv`)
- write every conversion between text and table (see [Strict Content Types](#strict-content-types))

### Source Names

- lowerCamelCase, one to three words, no number suffix: `ports`, `portCounters`, `chassis`; unique in its job.
- A noun for what the rows are, in the plural (singular for a single value), not for how they are obtained.
- A source that fetches is named after what it fetches: the SNMP table (`ifTable`), the WMI class without its prefix, in the plural (`Win32_DiskDrive`: `diskDrives`), the REST resource (`systemCollection`, `processors`), what the command lists (`volumes`).
- A source derived from others is named after its result: `xWithY` for a join that adds columns (`portsWithSpeeds`), a plain noun for the table the mapping reads (`ports`, `fans`).
- The same request has the same name in discovery and in collect; a connector that overrides a source of its header uses the header's name.
- A source name is also an AWK variable of its job (see [Connector Values in AWK](references-and-expressions.html#connector-values-in-awk)): it must not be a name that an AWK script of the job already uses.

The build rejects a source key written `source(n)`.

## 7. Design for Reviewability

Reviewers should infer behavior quickly.

- Keep source pipelines short and coherent.
- Use comments only where they explain non-obvious transforms.
- Group related monitors and avoid copy-paste drift.

## 8. Validate with Replay Tests

No connector change is complete until replay test behavior is understood.

- update emulation inputs when behavior intentionally changes
- update expected output only for deliberate semantic changes
- keep expected payload stable and host-normalized

## 9. Build Instances from an Inventory

An instance that a trusted `discovery` or `simple` run no longer returns is removed (see [When Instances Are Removed](monitors-and-jobs.html#when-instances-are-removed)). The rows that create the instances must list every entity that **exists**, not only the ones that are active, healthy, or reporting a value.

- Take the rows or the entries of the mapping (`forEachRowOf`, `forEachEntryOf`) from an inventory, and attach the statistics to it:
  - key the statistics with [`toMap`](computes/to-map.html) and read them from the rows of the inventory (`= serials[$1]`): an entity without statistics keeps its row, see [A Keyed Source Read from the Rows](mapping-metrics-semconv.html#a-keyed-source-read-from-the-rows);
  - or keep the inventory as the **left** table of a [`tableJoin`](sources/table-join.html) with `joinType: left` and `rightColumns`, so an entity without statistics keeps its row with empty cells (or look the statistics up from the inventory in an `awk` compute);
  - or split the monitor: `discovery` maps the inventory, `collect` maps the statistics. A row missing from a `collect` job never removes anything.
- Do not filter on a state or a value in a job that creates monitors: `Enabled` sensors only, interfaces `up` only, non-zero readings only, sensors that have a reading, `virsh list` without `--all`, `systemctl list-units` (only the units loaded in memory). Filter on a type or a class, and map the state as a metric.
- In a fan-out, a failed request must not drop the entity. With [`forEach`](objects.html#the-answers) and `continueOnFailure: true`, a failed entry stays in the answers: map the answers (`entry["entry"]`), not what the failed request would have returned (`/value/...`). Join the `executeForEachEntryOf` result back onto the inventory (left table, `joinType: left`); in an `awk` script calling `executeHttpRequest`, print the row with empty cells instead of skipping it with `next`.
- Entities defined by their activity (sessions, connected replicas, running queries) have no inventory: set [`removalDelay`](monitors-and-jobs.html#removaldelay) on the monitor, and prefer gauges to `rate()` / `fakeCounter()`, whose state restarts each time the instance is recreated.

### Why There Is No `right` or `full` Join

A `tableJoin` writes its `joinType`, `inner` or `left`, even though the engine defaults to `inner`: whether the rows of an entity can disappear is the first question a reviewer asks of a join, and the answer is on the join itself.

- No `right` join: a right join is a left join with the tables swapped. It keeps the same rows, only the order of the columns differs, and it is not faster: the join reads each table once either way. Offering both would give two ways to write every join, chosen arbitrarily, and make the reader check which side is the inventory. With left joins only, the table kept whole is always the left one, the inventory.
- No `full` join, which keeps the unmatched rows of both tables: no connector needs one, since the rows that create instances come from one inventory. It will be added when a connector needs it.

## 10. Read Named Values by Name

Many sources list their values as name;value rows: `SHOW GLOBAL STATUS` and the other status tables of a database, `key=value` lines, the properties of a device (name;value). Do not pivot such data into one wide row, whose mapping reads each value by its position: end the source with [`toMap`](computes/to-map.html), and read each value by its name.

Before, a pivot: each value is a SQL expression, and its position in the row is the only link between the query and the mapping.

```yaml
sources:
  status:
    type: sql
    query: |
      SELECT
        MAX(CASE WHEN VARIABLE_NAME = 'Uptime' THEN VARIABLE_VALUE END) AS uptime,
        ...
        MAX(CASE WHEN VARIABLE_NAME = 'Com_stmt_reprepare' THEN VARIABLE_VALUE END) AS com_stmt_reprepare
      FROM performance_schema.global_status
mapping:
  forEachRowOf: ${source::status}
  metrics:
    db.server.uptime: = $1
    ...
    db.server.mariadb.commands{db.mariadb.command.type="reprepare_statement"}: = $106
```

After, the rows as the server lists them, read by name in a [simple mapping](monitors-and-jobs.html#the-simple-mapping):

```yaml
sources:
  status:
    # Variable_name;Value: Uptime;86400
    type: sql
    query: SHOW GLOBAL STATUS
    computes:
    - type: toMap
      keyColumns: [ 1 ]
mapping:
  metrics:
    db.server.uptime: = status["Uptime"]
    db.server.queries{db.query.state="normal"}: = status["Queries"] - status["Slow_queries"]
    db.server.mariadb.commands{db.mariadb.command.type="reprepare_statement"}: = status["Com_stmt_reprepare"]
```

- Each value names what it reads, and a new value is one line of the mapping, not a column of the query and a renumbering of the mapping.
- Arithmetic between values moves from the query to the mapping. An operand that the server does not report gives no value: the metric is not collected.
- A variable that the server reports only in some configurations (a Galera variable, a plugin) is tested with `in` before it is read, see [Keyed Sources](references-and-expressions.html#keyed-sources).
- A value computed from several rows (a total of the `Com_` counters) is a [`prepare`](mapping-metrics-semconv.html#prepare) script that iterates the map.

## Strict Content Types

Every source result, and the result of every compute, is a **text**, a **table** or an **object** (see the [content types](computes/index.html#content-types)). MetricsHub checks every connector when it loads it and rejects each place where a step reads the wrong type, a table is interpolated in a string, a source reference is expected and something else is written, or a reference names no source.

> [!IMPORTANT]
> Every rule of this section is a load error: a connector that breaks any of them does not load. MetricsHub inserts no conversion: write each `toTable`, `toText` or other conversion the chain needs (see the [content types](computes/index.html#content-types)).

### Text, Table and Object Sources

What a source produces is the type at the end of its chain, as written:

| Text | Table | Object |
| --- | --- | --- |
| `commandLine`, `http`, `readFile`, `ipmi`, the `snmpGet` and `awk` sources with the default `output: text`, [`textUnion`](sources/text-union.html), a source with `executeForEachEntryOf` and a `json_array`, `json_array_extended` or custom `concatMethod` | every other source: `snmpTable`, `wmi`, `sql`, `static`, `listFiles`, `tableJoin`, `tableUnion`, `internalDbQuery`, the `snmpGet` and `awk` sources with `output: table`, ... | an `http` source with `output: object` |
| a chain ending in `toText` or in an `awk` compute with the default `output: text` | a chain ending in `toTable`, `json2Table`, `json2List`, `xml2Csv`, an `awk` compute with `output: table` or any other compute (but `append`, `prepend`, `replace` and `substring` without a `column`, which keep the text they read, see [Text Or Table](#text-or-table)) | a chain ending in `toObject` or `toMap` |

A source with a `forEach` produces what its entries give: a list of answers for objects, a text or a table otherwise, as `executeForEachEntryOf`.

A `copy` produces what the chain of the source it copies ends in, also when that source comes back empty, or fails with [`continueOnFailure: true`](sources/index.html#continueonfailure): an empty text for a text, an empty table for a table, an empty object for an object. A `tableUnion` is always a table: a union whose members are texts is rejected (see [Texts in a Union](sources/table-union.html#texts-in-a-union)).

### Table Consumers

These read a table. An object there is rejected (`OBJECT_FEEDS_TABLE`): read it with `forEachEntryOf`, `forEach` or by its name. A text there is rejected (`TEXT_FEEDS_TABLE`): end its source with a `toTable`, or an `awk` with `output: table`, a `json2Table` or an `xml2Csv`, or declare `output: table` on an `awk` or `snmpGet` source.

- `leftTable` and `rightTable` of a [`tableJoin`](sources/table-join.html);
- the members of a [`tableUnion`](sources/table-union.html), with their own rules: a union of texts only is rejected once (`TABLE_UNION_OF_TEXTS`), a union of texts and tables is rejected `MIXED_UNION` plus `TEXT_FEEDS_TABLE` for each text member;
- the `forEachRowOf` of a mapping (a mapping without it is simple and reads no table, see [The Simple Mapping](monitors-and-jobs.html#the-simple-mapping));
- the result source of a tool that declares `columns` (see [tools](tools.html));
- the computes that work on columns: every compute but `awk`, `json2Table`, `json2List`, `xml2Csv`, `toMap`, `toObject`, `toTable` and `toText`, except `append`, `prepend`, `replace` and `substring` without a `column` (see [Text Or Table](#text-or-table));
- the tables of an [`internalDbQuery`](sources/internal-db-query.html);
- the `source` of `executeForEachEntryOf`;
- a `${source::...}` reference in the `variables` of an `awk`, which also takes an object;
- a [`toMap`](computes/to-map.html) with `keyColumns`.

### Text Consumers

These read a text. A table there is rejected (`TABLE_FEEDS_TEXT`), and so is an object (`OBJECT_FEEDS_TEXT`): end its source with a [`toText`](computes/to-text.html).

- the members of a [`textUnion`](sources/text-union.html);
- `toObject`, `xml2Csv` and `toTable`, and `json2Table` and `json2List`, which also read an object.

### Object Consumers

These read an object. A text or a table there is rejected (`OBJECT_EXPECTED`): write `output: object` on the `http` source, or a [`toObject`](computes/to-object.html).

- the `forEachEntryOf` of a mapping;
- a [`toMap`](computes/to-map.html) with a `key`.

The `in` of a [`forEach`](objects.html#run-a-source-for-each-entry-foreach) reads an object or a table, a [`toText`](computes/to-text.html) turns either into a text, and an [`awk`](computes/awk.html) compute reads any type.

### Text Or Table

`append`, `prepend`, `replace` and `substring` read a table with a `column`, and a text without. The two other combinations are rejected (`COLUMN_ON_TEXT`, `NO_COLUMN_ON_TABLE`): write no `toTable` before the form without `column`.

An `awk` compute reads either type as it is, and so do an `awk` source whose `input` is a single reference and the [`prepare`](mapping-metrics-semconv.html#prepare) script of a mapping: its `input` references a text or a table.

### Interpolated Fields

A `${source::...}` reference inside a string field is replaced by the text of that source. These fields must reference texts: a table there is rejected (`TABLE_INTERPOLATED`), and so is an object (`OBJECT_INTERPOLATED`): read it by its name in an expression. Convert the table with an explicit `toText` in its source, or extract the value as a text, for example with an `awk` that prints it.

- `url`, `path`, `header`, `body` and `authenticationToken` of an `http` source (see [Authentication Token](sources/http.html#authentication-token));
- the command line of a `commandLine` source, and the other string fields of a source;
- the cells of a [`static`](sources/static.html) source;
- the values of computes, such as the `value` of `append` or `prepend`;
- the values of a `mapping`: attributes, metrics, ... (not its `forEachRowOf` nor the `input` of its `prepare`, which read a source);
- the `input` of an `awk` source written as a template, such as `MODE;${source::raw}`.

The sources that read their references as sources interpolate nothing: `copy`, `tableUnion`, `textUnion`, `tableJoin`, and an `awk` source whose `input` is a single reference.

### Source References

These fields name the source that MetricsHub reads: anything but a source reference there is rejected (`NOT_A_REFERENCE`). A hard-coded table belongs in a [`static`](sources/static.html) source, which they reference.

- the `forEachRowOf` and the `forEachEntryOf` of a mapping, and the `input` of its `prepare`: a bare source name is not a reference;
- the `source` of a tool `result`;
- the `source` of `executeForEachEntryOf`, and the `in` of a `forEach`;
- the `source` of each table of an `internalDbQuery`;
- the `from` of a `copy`.

### Unresolved References

A `${source::...}` reference to a source the connector does not have is rejected (`UNRESOLVED_REFERENCE`), wherever it is: a source, a member of a `textUnion`, a compute, an `awk` variable, `executeForEachEntryOf`, a mapping or a tool result. MetricsHub looks the reference up exactly as it does when the connector runs: a short reference (`${source::name}`) is made absolute when the connector loads, and one that cannot be made absolute stays short and finds no source. There is no other fallback.

### Rules and Hints

| Rule | Hint | Rejected for |
| --- | --- | --- |
| `TEXT_FEEDS_TABLE` | write a toTable, or output: table on an awk or snmpGet source (for the table of a mapping: write a toTable, output: table on an awk or snmpGet source, or neither forEachRowOf nor source) | A text read by a table consumer. |
| `TABLE_FEEDS_TEXT` | write a toText | A table read by a text consumer. |
| `OBJECT_FEEDS_TABLE` | read the entries with forEachEntryOf or forEach, the object by its name in AWK, or write a json2Table | An object read by a table consumer. |
| `OBJECT_FEEDS_TEXT` | write a toText, or read the object by its name in AWK | An object read by a text consumer. |
| `OBJECT_INTERPOLATED` | read the object by its name in AWK, or write a toText | An object referenced in an interpolated field, or as the `input` of an `awk` source or of a `prepare`. |
| `OBJECT_EXPECTED` | write a toObject, or output: object on an http source. A table is read with forEachRowOf | A text or a table read by an [object consumer](#object-consumers). |
| `UNSUPPORTED_OUTPUT` | output: object is for an http source that returns its body, output: table for awk and snmpGet | An `output` that the source or the compute cannot give, such as `output: object` with `resultContent: header`. |
| `INVALID_EXPRESSION` | write = and an AWK expression | A `where`, the `key` of a `toMap`, or an expression in a field of a `forEach` source that does not compile, or that holds a reference or a macro. |
| `INVALID_ENTRIES` | see forEachEntryOf and forEach in the Connector Developer Guide | An `entries` that is not a path, an `entryAs` that is not an AWK name, a `concatMethod` that cannot combine the results, an expression in a field that takes none or in a source without `forEach`, a `$1` in the `url` or the `path` of a `forEach` source (see [Objects](objects.html)). |
| `COLUMN_IN_ENTRY_MAPPING` | read the entry in an expression: = entry["name"] | A column (`$1`) in a text value of a `forEachEntryOf` mapping. |
| `TABLE_UNION_OF_TEXTS` | use textUnion | A `tableUnion` whose members are all texts, once per union. |
| `MIXED_UNION` | convert the members to one type | A `tableUnion` of texts and tables, once per union, plus a `TEXT_FEEDS_TABLE` for each text member. |
| `STRING_LITERAL_ROWS` | write a list of rows, or exactly one source reference per table | A string that is not a source reference in `tables`, `leftTable` or `rightTable` (see [Writing Table Literals](sources/table-union.html#writing-table-literals)). |
| `NOT_A_REFERENCE` | reference a source, a static source holds a hard-coded table | Anything but a source reference in a field listed in [Source References](#source-references). |
| `TABLE_INTERPOLATED` | interpolate a text | A table referenced in an interpolated field. |
| `UNRESOLVED_REFERENCE` | reference an existing source | A reference to a source the connector does not have. |
| `COLUMN_IN_SIMPLE_MAPPING` | write forEachRowOf, or reference a text source | A column (`$1` or `$0`) in a text value, not an `=` expression, of a simple mapping: a mapping without `forEachRowOf` (see [The Simple Mapping](monitors-and-jobs.html#the-simple-mapping)). |
| `KEYS_WITH_SIMPLE_MAPPING` | remove the keys, or write forEachRowOf | `keys` on a monitor whose instances a simple mapping creates (the mapping of its `simple` or `discovery` job): its one instance has no key attributes. |
| `TABLE_MAPPING_WITHOUT_SOURCE` | write forEachRowOf, or remove the type | A mapping that writes the legacy `type: table` without `forEachRowOf` nor `source` (see [Legacy Spelling](mapping-metrics-semconv.html#legacy-spelling)). |
| `SOURCE_IN_SIMPLE_MAPPING` | remove the type | A mapping that writes the legacy `type: simple` with a `forEachRowOf` or a `source`. |
| `DEPRECATED_SYNTAX` | remove or rename it | The `json2Csv` or `json2csv` compute type (rename it `json2Table`), the `parsingMode` property of a `json2Table` compute, the `input`, `keep`, `exclude`, `separators` and `selectColumns` properties of an `awk` compute, and the `inputFormat` and `separators` properties of an `awk` source (remove them). See [Legacy and Compatibility](legacy-and-compatibility.html). |

Each finding is logged at ERROR when the connector loads, and the load error lists every finding. The message names the rule, the source, the location, the expected and actual types, and the hint:

```text
Connector MyConnector - Content type check: TEXT_FEEDS_TABLE in ${source::monitors.disk.discovery.sources.disks} at keepColumns #0: expected TABLE, actual TEXT (write a toTable, or output: table on an awk or snmpGet source)
```

The location is a compute with its position among the written computes, counted from 0 (`keepColumns #0`, `append #1 value`), a field (`tables[1]`, `leftTable`, `header`, `authenticationToken`, `variables.rows`, `forEach.in`), a mapping (`monitors.disk.discovery.mapping`, `monitors.disk.discovery.mapping.forEachRowOf`, `monitors.disk.discovery.mapping.prepare.input`, `monitors.disk.discovery.mapping.attributes.name`) or a tool result (`tools.listDisks.result`), followed by `-> ${source::...}` when a reference is at fault. For a mapping or a tool, the source named is the one the mapping or the tool reads.

The monitors defined in the configuration of a resource are checked too, with `(monitors of a resource)` as the connector: monitors that break a rule do not load.

## Anti-Patterns To Avoid

- many scalar queries where one table query would do
- long replacement chains instead of translation tables
- a run of computes that one `awk` script writes
- IDs derived from mutable names
- hidden dependency on locale-specific output text
- filtering the rows that create monitors on a state or a value
- an inner join or a fan-out that drops the row of an entity whose statistics are missing
- a text read as a table, or a table interpolated in a string, without an explicit conversion
- name;value data pivoted into one wide row read by position (`$106`), instead of a keyed source read by name

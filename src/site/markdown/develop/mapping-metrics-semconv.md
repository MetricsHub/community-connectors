keywords: mapping, forEachRowOf, forEachEntryOf, prepare, metrics, semconv, attributes, helper functions
description: Learn how to map source data to attributes/metrics, reuse semantic conventions, and apply mapping helper functions consistently.

# Mapping, Metrics, and Semconv

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

This page explains how raw source columns become structured telemetry exported as OpenTelemetry Resources and metrics.

## Mapping Block Overview

```yaml
mapping:
  forEachRowOf: ${source::sensors}
  attributes:
    id: = $1
    name: = $2
    hw.parent.type: enclosure
    hw.parent.id: 0
  metrics:
    hw.status{hw.type="fan"}: = $3
    hw.fan.speed: = $4
  conditionalCollection:
    hw.fan.speed: = $4
```

A value that starts with `=` is an AWK expression, evaluated for each row: `= $1` is the first column. Any other value is a text, used as written (`enclosure`, `0`). See [Mapping Expressions](references-and-expressions.html#mapping-expressions).

[`forEachRowOf`](#foreachrowof) names the table of the mapping: the mapping is evaluated on each row of that source. [`forEachEntryOf`](#foreachentryof) does the same for the entries of an [object](objects.html), the document of a REST API: `= disk["serialNumber"]`. A mapping without `forEachRowOf` nor `forEachEntryOf` is a simple mapping: it reads no table and is evaluated once, and its values read no column: constants, `${source::...}` references to sources that end in a text, and expressions on names (a text source, an object, the variables of `prepare`). See [The Simple Mapping](monitors-and-jobs.html#the-simple-mapping).

A mapping can run an AWK program before its values, on a text or a table, and read in its values the variables that the program sets: see [`prepare`](#prepare).

## From Table Rows to OpenTelemetry Resources

`forEachRowOf` references a source that ends in a table.

For a `multiInstance` monitor, each row of that table is treated as one instance of the monitor type. At export time, that instance becomes one OpenTelemetry Resource.

- `attributes` populate the Resource attributes that identify and describe that instance.
- `metrics` define the metric values attached to that Resource.
- Metric labels written in the metric key, such as `hw.status{hw.type="fan"}`, are metric-specific attributes, not Resource attributes.

## One Row = One Monitor Instance

`forEachRowOf` must reference a source that ends in a table.
For multi-instance jobs, **each row creates one instance** of the monitor, and that instance is exported as one OpenTelemetry Resource. A mapping without `forEachRowOf` nor `forEachEntryOf` reads no table: it is evaluated once, and maps a single instance in a `simple` or `discovery` job (see [The Simple Mapping](monitors-and-jobs.html#the-simple-mapping)).

Example input table:

Here, `$1` through `$5` refer to the first through fifth columns of each row.

> [!TABS]
>
> - <span class="fa-solid fa-table-list"></span> Table View
>
>   | $1 | $2 | $3 | $4 | $5 |
>   | --- | --- | --- | --- | --- |
>   | fan01 | Fan A | ok | 10200 | Nominal |
>   | fan02 | Fan B | failed | 0 | Not spinning |

With mapping:

```yaml
attributes:
  id: = $1
  name: = $2
metrics:
  hw.status{hw.type="fan"}: = $3
  hw.fan.speed: = $4
```

two monitor instances are produced, one for `fan01`, one for `fan02`. In practice, this means two OpenTelemetry Resources are exported:

- Resource 1: attributes such as `id=fan01` and `name=Fan A`, with metrics attached from `$3` and `$4`
- Resource 2: attributes such as `id=fan02` and `name=Fan B`, with metrics attached from `$3` and `$4`

The converse also holds: when a trusted run of a `discovery` or `simple` job no longer returns the row of an instance, the instance is removed, at the next collect for a `simple` job and at the next discovery cycle for a `discovery` job. See [When Instances Are Removed](monitors-and-jobs.html#when-instances-are-removed).

## Property Semantics

| Property | Purpose |
| --- | --- |
| `forEachRowOf` | The reference of a source that ends in a table (`${source::sensors}`). The mapping is evaluated on each row: one instance per row. Without it nor `forEachEntryOf`, the mapping is simple: it reads no table and is evaluated once. See [`forEachRowOf`](#foreachrowof). |
| `forEachEntryOf` | The reference of a source that ends in an [object](objects.html). The mapping is evaluated on each of its entries: one instance per entry. With `entries` and `entryAs`, see [`forEachEntryOf`](#foreachentryof). |
| `where` | An expression, with `forEachRowOf` or `forEachEntryOf`: the rows or the entries for which it is false are skipped (`where: = $3 != "Absent"`). |
| `prepare` | An AWK program (`script`) that runs before the values, on an optional `input`. The values read the variables it sets. See [`prepare`](#prepare). |
| `attributes` | Resource attributes exported on the OpenTelemetry Resource. |
| `metrics` | Metric expressions and values attached to that Resource. |
| `conditionalCollection` | Gate collection when key value is empty/invalid. |

The `source` and `type` properties of a mapping are the legacy spelling, see [Legacy Spelling](#legacy-spelling).

## `forEachRowOf`

`forEachRowOf` is the reference of a source that ends in a table. The mapping is evaluated on each row of that table: one monitor instance per row in a `discovery` or `simple` job, one update per row in a `multiInstance` collect. A collect that runs for one instance reads the first row of that table only: a `monoInstance` collect, and any `collect` of a singleton.

```yaml
mapping:
  forEachRowOf: ${source::disks}   # a source that ends in a table: one instance per row
  attributes:
    id: = $1
    name: = $2
  metrics:
    hw.temperature: = $3
```

- It is a `${source::...}` reference and nothing else, as everywhere in a connector outside AWK: `${source::disks}` for a source of the same job, `${source::beforeAll.files}` or `${source::monitors.enclosure.discovery.sources.rows}` for a source of `beforeAll` or of another job (see [Relative vs Absolute](references-and-expressions.html#relative-vs-absolute)).
- A bare name (`forEachRowOf: disks`) does not load (`NOT_A_REFERENCE`). A source is read by its bare name only in AWK: an `=` value, the `prepare` script, an `awk` source or compute.
- A reference to a source that ends in a text does not load (`TEXT_FEEDS_TABLE`): end that source with a `toTable`, declare `output: table` on an `awk` or `snmpGet` source, or write no `forEachRowOf` and read the text in the values.
- A reference to a source the connector does not have does not load (`UNRESOLVED_REFERENCE`).
- A mapping without `forEachRowOf` nor `forEachEntryOf` is a simple mapping: it reads no table and is evaluated once. In a `simple` or `discovery` job, it makes the monitor type a singleton. See [The Simple Mapping](monitors-and-jobs.html#the-simple-mapping).

### `forEachEntryOf`

`forEachEntryOf` is the reference of a source that ends in an object: an `http` source with `output: object`, for instance. The mapping is evaluated on each of its entries.

```yaml
mapping:
  forEachEntryOf: ${source::enclosures}
  entries: /members/fanBays            # the fans of every member
  entryAs: fan
  where: = fan["devicePresence"] != "Absent"
  attributes:
    id: = fan["serialNumber"]
    hw.parent.type: enclosure
    hw.parent.id: = parents[0]["name"] # the member that holds the fan
  metrics:
    hw.status{hw.type="fan"}: = translate("FanStatus", fan["status"])
```

See [Map the Entries](objects.html#map-the-entries-foreachentryof) for its properties, the variables of an entry and `translate()`.

### A Keyed Source Read from the Rows

A source that ends in a [`toMap`](computes/to-map.html) is a map in AWK: a value reads it with a cell of the row, `= serials[$1]`, or with a member of the entry, `= serials[disk["id"]]`. This joins sources without a `tableJoin`: the table of `forEachRowOf` stays the inventory, one row per disk, and each keyed source adds what it knows of that disk.

```yaml
monitors:
  physical_disk:
    simple:
      sources:
        disks:
          # id;model, one row per disk: disk1;SSD
          type: commandLine
          commandLine: /opt/acme/bin/acmecli disk list
          computes:
          - type: toTable
        serials:
          # id;serial: disk1;S1A2B3
          type: commandLine
          commandLine: /opt/acme/bin/acmecli disk serials
          computes:
          - type: toTable
          - type: toMap
            keyColumns: [ 1 ]
        health:
          # id;status;errors: disk1;ok;0
          type: commandLine
          commandLine: /opt/acme/bin/acmecli disk health
          computes:
          - type: toTable
          - type: toMap
            keyColumns: [ 1 ]
      mapping:
        forEachRowOf: ${source::disks}
        attributes:
          id: = $1
          model: = $2
          serial_number: = serials[$1]
        metrics:
          hw.status{hw.type="physical_disk"}: = health[$1][1]
          hw.errors{hw.type="physical_disk"}: = health[$1][2]
```

- `serials` has one column besides its key: its element is the serial. `health` has two: its element is the row, `health[$1][1]` its status and `health[$1][2]` its error count, indexed from 0, key included.
- A disk that a keyed source lacks keeps its instance, since `disks` makes the rows (see [Build Instances from an Inventory](design-principles.html#9-build-instances-from-an-inventory)). Its values read the empty text: its `serial_number` is empty, its `hw.errors` is not collected (a `Cannot parse` WARN in the log at each run says so), and its `hw.status` matches none of its states. Test the key with `in` where a default value applies, see [Keyed Sources](references-and-expressions.html#keyed-sources).
- A keyed read matches keys differently from a [`tableJoin`](sources/table-join.html#how-the-join-works): the key is exact (`Disk0` does not find `DISK0`), the last row of a key wins where a `tableJoin` keeps the first, and an empty key cell is a key (`""`). Object paths, which match in any order and case, need the `keyType: Wbem` of a `tableJoin`.

### Legacy Spelling

`source` and `type` are the legacy spelling of a mapping: `source` names its table in MetricsHub 3.9.08 and earlier. MetricsHub still reads them, but they are deprecated and will be removed in a future version:

| Legacy | Write |
| --- | --- |
| `source: ${source::disks}` | `forEachRowOf: ${source::disks}` |
| `type: table` | Nothing: remove it. |
| `type: simple` | Nothing: remove it. |

- `source: ${source::disks}` in a mapping means exactly `forEachRowOf: ${source::disks}`.
- `type` only confirms what the mapping is. `type: table` without a table does not load (`TABLE_MAPPING_WITHOUT_SOURCE`), and neither does `type: simple` with a table (`SOURCE_IN_SIMPLE_MAPPING`).
- A mapping that writes both `forEachRowOf` and `source` is not read: the connector fails to parse (`... sets both forEachRowOf and source: write forEachRowOf alone`).
- With [`extends`](reuse-and-configuration.html#merge-rules), the spelling that the extending connector writes for a mapping replaces the one it inherits: its `forEachRowOf` drops an inherited `source`, and its `source` an inherited `forEachRowOf`.
- The `source` of a tool `result`, of an `executeForEachEntryOf` and of a table of an `internalDbQuery` keep their name, and so does the `from` of a `copy`.
- For the `monitors` of the resources in `metricshub.yaml`, the agent logs one warning each time it loads the configuration. A connector gets no warning.

  ```text
  Configuration - 3 mappings of the monitors of the resources set type or source, which are deprecated: write forEachRowOf instead of source, and no type. First: resources.myhost.monitors.disk.simple.mapping.
  ```

## `prepare`

`prepare` is an AWK program that the mapping runs before its values. The `=` values of the mapping read the variables and the arrays that it leaves.

Several values out of one text, on the single instance of the monitor type:

```yaml
monitors:
  temperature:
    simple:
      sources:
        sensorOutput:
          type: commandLine
          commandLine: /opt/acme/bin/acmecli sensor show
      mapping:
        prepare:
          input: ${source::sensorOutput}
          script: |
            BEGIN { errors = 0 }
            /^Name: / { name = $2 }
            /^Temperature: / { temperature = $2 }
            /^[0-9]+ error/ { errors = $1 }
        attributes:
          id: sensor
          name: = name
        metrics:
          hw.temperature: = temperature
          hw.errors: = errors
```

A second source joined to the rows by a key:

```yaml
monitors:
  temperature:
    simple:
      sources:
        sensors:
          type: commandLine
          commandLine: /opt/acme/bin/acmecli sensor list
          computes:
          # id;name
          - type: awk
            output: table
            script: |
              { print $1, $2 }
        details:
          type: commandLine
          commandLine: /opt/acme/bin/acmecli sensor details
      mapping:
        forEachRowOf: ${source::sensors}
        prepare:
          input: ${source::details}
          script: |
            /^Temperature / { temp[$2] = $3 }
        attributes:
          id: = $1
          name: = $2
        metrics:
          hw.temperature: = temp[$1]
```

The script builds `temp` because `details` is a text. A table needs no script: key it, and the values read it directly (see [A Keyed Source Read from the Rows](#a-keyed-source-read-from-the-rows)).

A keyed source, iterated: the script sums the counters whose name ends with `_errors`, whatever counters the controller reports:

```yaml
monitors:
  disk_controller:
    simple:
      sources:
        counters:
          # one line per counter: read_errors=3
          type: commandLine
          commandLine: /opt/acme/bin/acmecli controller counters
          computes:
          - type: toTable
            separator: "="
          - type: toMap
            keyColumns: [ 1 ]
      mapping:
        prepare:
          script: |
            BEGIN {
              errors = 0
              for (name in counters) {
                if (name ~ /_errors$/) {
                  errors += counters[name]
                }
              }
            }
        attributes:
          id: controller
        metrics:
          hw.errors{hw.type="disk_controller"}: = errors
```

| Property | Description |
| --- | --- |
| `input` | Optional. Exactly one `${source::...}` reference, as in `forEachRowOf`: a bare name does not load (`NOT_A_REFERENCE`), nor does a source the connector does not have (`UNRESOLVED_REFERENCE`). The source ends in a text or in a table: an object is read by its name, without `input`. The script reads a text line by line, its fields split as in any AWK script. It reads a table row by row: the cells are `$1`...`$NF`, whatever they hold, as an `awk` source or compute reads a table (see [Table Input And Output](computes/awk.html#table-input-and-output)). Without `input`, the script has only its `BEGIN` and `END` rules. |
| `script` | An AWK program, written in the mapping or in an embedded file (`${file::prepare.awk}`). |
| `persistent` | Optional, `false` by default. `true` to start the script with the global variables and the arrays that it left at its last successful run, as an [`awk` compute](computes/awk.html#persistent-variables) does. See [When It Runs](#when-it-runs). |

### When It Runs

The script runs once per evaluation of the mapping, before any value: once per run of the job, and once per instance in a `monoInstance` collect. With `forEachRowOf`, it runs once for the whole table, not once per row.

With `persistent: true`, each run of the script starts with the variables and the arrays that it left at its last successful run, on the same host, in the same job, and for the same instance in a `monoInstance` collect. Only what the script leaves is kept: what the values assign (`= ++n`) is not. A collect whose `forEachRowOf` table is empty does not run the script. The other rules are those of the [`awk` compute](computes/awk.html#persistent-variables): `BEGIN` runs on every run, the connector values and the sources are given again, a failed script keeps nothing.

### What the Values Read

- The global variables and the arrays that the script leaves are variables of every `=` value of the mapping: `= name`, `= temp[$1]`.
- An array filled from one source and read with a cell of the row joins two sources without a `tableJoin`. A table source does it without a script: end it with a [`toMap`](computes/to-map.html).
- A keyed source is a map in the script as in the values: `for (k in counters)` iterates its keys.
- The script and the values share their variables as the statements of one AWK program do: a value reads what the script set, as a later statement of a script reads what an earlier one set. Only their numbers differ (see [Numbers](#numbers)).
- What the script prints (`print`, `printf`) goes nowhere.

### Functions

The script has the functions of an [`awk` compute](computes/awk.html#functions): the AWK built-ins, the gawk functions, and the MetricsHub utility functions such as `join` (see [In Every Script](sources/awk.html#in-every-script)). It runs in the same [sandbox](sources/awk.html#sandbox).

It does not have the mapping functions (`rate`, `fakeCounter`, `megaBit2Byte`, `lookup`...): a script that calls one does not compile. Call them in the values:

```yaml
mapping:
  prepare:
    input: ${source::sensorOutput}
    script: |
      /^[0-9]+ error/ { errors = $1 }
  metrics:
    hw.errors: = rate(errors)
```

### Names

- The constants, the connector variables and the sources of the job are variables of the script, read by their name, as in an `=` value and as in an `awk` source or compute: a text source is a text, a table source is an array of rows, and an [object](objects.html#read-an-object-in-awk) its maps and lists. See [Connector Values in AWK](references-and-expressions.html#connector-values-in-awk).
- A connector value is the initial value of its variable: what the script assigns stays, and the values read it.
- A function of the script cannot have the name of a constant, a connector variable or a source that a value of the mapping reads: the script fails.

### Numbers

The script has the lenient numbers of an `awk` source or compute, as any AWK script that reads what a device wrote. In arithmetic, a text that does not start with a number (`N/A`), the empty text, a field the line does not have and a variable never assigned are 0, and a text that starts with a number is that number (`42C` is 42).

The values of the mapping are not lenient: there, arithmetic on a text that is not a number, or on a variable that the script never set (`= errors * 2`), gives no value, as in any [mapping expression](references-and-expressions.html#mapping-expressions).

So a text that is not a number enters what the script computes as 0, and the value reports the result:

```awk
# A line whose second field is N/A adds 0, and still counts
{ total += $2; count++ }
END { if (count) mean = total / count }
```

Guard the rule when that 0 gives a false value, and only then (see [Awk Or Computes](computes/index.html#awk-or-computes)):

```awk
# The rule runs on numbers only
$2 ~ /^[0-9]+$/ { total += $2; count++ }
END { if (count) mean = total / count }
```

Without a line that holds a number, `mean` is never set, and the metric that reads it is not collected (see [A Variable Never Set](#a-variable-never-set)).

### A Variable Never Set

A variable that the script never sets, because the line that sets it is not in the text this time, is an AWK variable that was never assigned: the empty text, and not a number. The attribute that reads it is empty, and the metric that reads it is not collected at that run.

In the script itself, arithmetic counts such a variable as 0 (see [Numbers](#numbers)): `END { free = size - used }` sets `free` to 0 when no line set `size`, and the value reports it. Test the variable first:

```awk
END { if (size != "") free = size - used }
```

Set a default in `BEGIN` when a value must always exist:

```awk
BEGIN { errors = 0 }
/^[0-9]+ error/ { errors = $1 }
```

### A Failed Script

The script fails when:

- it does not compile;
- it throws a runtime error: an invalid regular expression, for instance;
- it exits with a code other than 0;
- it references an embedded file the connector does not have;
- its `input` is a source of another job or of `beforeAll` that failed, or that did not run because a source before it failed. A failed source of the job itself stops the job before the mapping. A source that fails with [`continueOnFailure: true`](sources/index.html#continueonfailure) does not fail the script: it gives an empty input, so the script runs its `BEGIN` and `END` rules only, and the values read what these set. Set the defaults in `BEGIN`.

Then:

- MetricsHub logs one warning.
- Nothing is mapped for that run. In a `monoInstance` collect, nothing is mapped for that instance, and the others are collected.
- The existing instances are kept: the run is not trusted, so no instance is removed (see [When Instances Are Removed](monitors-and-jobs.html#when-instances-are-removed)).
- The incremental sources (`eventLog`, `ipmiSel`, `readFile` with `log: true`, `listFiles` with `modifiedSince: lastPoll`) return the same entries again at the next run.

```text
Hostname myhost - Connector MyConnector - temperature simple mapping: the prepare script exited with code 3: nothing is mapped.
```

The warning says what happened: `does not compile (<compiler message>)`, `failed with <exception>`, `exited with code 3`, `reads a source that failed`, or `does not reference one embedded file of the connector`. `<exception>` is the name of the exception, followed by the name of its cause in parentheses when it has one. It starts with `AwkRuntimeException` for a runtime error.

`exit` and `exit 0` end the script normally: what it set is kept, and its `END` rules run. A script can `exit 1` on purpose to map nothing.

MetricsHub does not check the script when it loads the connector: a script that does not compile is a warning at each run. The review checks it, see the [AWK Review Checklist](references-and-expressions.html#awk-review-checklist).

### When to Use It

- Several values come out of one text that is not one name and value per line (a command output of mixed formats, such as the `sensor show` example above), and a table would have to be built only to be read once. In a `monoInstance` collect, this is one text per instance. A report of one `key: value` per line takes a `toTable` (`separator: ": "`) and a [`toMap`](computes/to-map.html) instead, read with `= report["key"]`.
- A second source, a text, is joined to the rows by a key. A table is keyed instead, with no script.
- A value is computed from several rows of a keyed source: a total, a count, a maximum.

Without a computation, a value reads a keyed source directly (`= status["Uptime"]`): no script is needed.

## Defining Metric Metadata (`metrics:` Section)

The top-level `metrics:` section declares the **metadata** of each metric your connector emits — not its values (those come from `mapping.metrics`). A metric definition has exactly three properties:

```yaml
metrics:
  hw.fan.speed:
    description: Fan speed.
    type: Gauge
    unit: rpm
  hw.enclosure.energy:
    description: Energy consumed by the enclosure.
    type: Counter
    unit: J
  hw.status:
    description: 'Operational status: 1 (true) or 0 (false) for each of the possible states.'
    type:
      stateSet: [ degraded, failed, ok ]
```

| Property | Default | Description |
| --- | --- | --- |
| `unit` | `""` | Unit following OpenTelemetry/UCUM conventions (`Cel`, `J`, `By`, `rpm`, `1`, ...). |
| `description` | `""` | Human-readable description exported with the metric. |
| `type` | `Gauge` | Either an instrument enum — `Gauge`, `Counter`, `UpDownCounter` — or a state-set object (below). |

For status metrics, `type` takes the object form:

```yaml
type:
  stateSet: [ degraded, failed, ok ]   # the possible states
  output: UpDownCounter                # optional, default: UpDownCounter
```

Each state becomes a boolean time series (1 = active). Your `translate` computes must therefore produce exactly the state names declared in `stateSet`; a translation (typically `default: UNKNOWN`) may give `UNKNOWN` for a vendor value that reports no health, and then no state is reported, while `critical` or another undeclared value silently hides the failure (see [Rules for Metric and Attribute Naming](RULES_FOR_METRICS.html)). See [Reuse and Configuration](reuse-and-configuration.html) for translation tables.

## Semconv Reuse Strategy

You rarely write `metrics:` definitions yourself. The connectors under `src/main/connector/semconv/` (`Hardware`, `System`, `Storage`, `Database`, `K8s`) are **metric metadata dictionaries** — pure `metrics:` maps aligned with OpenTelemetry semantic conventions. Inherit the relevant one:

```yaml
extends:
- ../../semconv/Hardware
```

and every `hw.*` metric you emit in `mapping.metrics` automatically carries the official unit, description, and type. Only declare a local `metrics:` entry when:

- you introduce a metric that no semconv dictionary defines (check them first — and check OpenTelemetry semantic conventions before inventing a name), or
- you deliberately need to override the inherited metadata.

## Metric Metadata Precedence

1. Connector-level `metrics` (usually inherited from a semconv connector via `extends`)
2. Monitor-level `metrics` override — each monitor may carry its own `metrics:` map with the same shape (only when needed)

Use monitor-level overrides sparingly and document why.

## Mapping Helper Functions

Mapping expressions (`= ...`) have helper functions. Frequently used ones include:

- `fakeCounter(value)`
- `rate(value)`
- `milliVolt2Volt(value)`
- `megaBit2Byte(value)`
- `mebiByte2Byte(value)`
- `megaHertz2Hertz(value)`
- `percent2Ratio(value)`
- `boolean(value)`
- `legacyLinkStatus(value)`

Example:

```yaml
metrics:
  hw.enclosure.energy: = fakeCounter($7)
  hw.network.bandwidth.limit: = megaBit2Byte($18)
```

Function names are case-sensitive in an expression: `megabit2byte($18)` is an unknown function.

## Virtual Machine Power

Map the number of virtual CPUs of each `vm` monitor to `hw.vm.vcpu.count`. The hardware extension shares the power of the host (or of the parent monitor that reports the VMs' power) among its online VMs by vCPU count, and collects `hw.vm.power_ratio` and `hw.power{hw.type="vm"}` itself:

```yaml
metrics:
  hw.vm.vcpu.count: = $2
  hw.power_state{hw.type="vm"}: = $3
```

Map `hw.vm.power_ratio` or `hw.power{hw.type="vm"}` only when the platform reports the real value: it then replaces the estimate.

## Labeling and Attribute Discipline

- Keep labels stable and semantically meaningful.
- Do not create ad-hoc labels that explode cardinality.
- Use existing key conventions before introducing new ones.

The full naming rules — domains, attribute-driven dimensions, vendor handling — are on [Metric and Attribute Naming](RULES_FOR_METRICS.html).

## Recommended Pattern

- Normalize and filter in computes first.
- Keep mapping shallow and easy to review.
- Prefer explicit resource topology attributes (`hw.parent.*`) where relevant.

## Common Mistakes

- mapping directly from unnormalized vendor statuses
- using mutable display names as identifiers
- introducing new metric names where existing semconv names already apply
- forgetting that column positions change when computes alter table shape
- reading a column in a mapping without `forEachRowOf`: it has no column, so `= $1` is empty, and a text that holds `$1` does not load (`COLUMN_IN_SIMPLE_MAPPING`)
- writing a bare source name in `forEachRowOf` or in `prepare.input` instead of a `${source::...}` reference (`NOT_A_REFERENCE`)
- calling a mapping function (`rate`, `fakeCounter`...) in a `prepare` script: it does not compile, call it in the value
- arithmetic in a `prepare` script on a field that may not be a number, where its 0 is a wrong value (a mean, a temperature): the text counts as 0, and the value reports it. Guard that rule only (see [Numbers](#numbers))
- a `prepare` script that copies a table source into an array (`{ serial[$1] = $2 }`), or a `tableJoin` that only brings a column to the rows: end that source with a [`toMap`](computes/to-map.html) and read it by key, once its keys match the rows exactly, case included (see [A Keyed Source Read from the Rows](#a-keyed-source-read-from-the-rows))
- reading a key that the device may not report without testing it with `in` first (see [Keyed Sources](references-and-expressions.html#keyed-sources))

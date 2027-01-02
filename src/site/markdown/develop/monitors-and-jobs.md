keywords: monitors, jobs, discovery, collect, simple, multiInstance, monoInstance, keys, instance identity, forEachRowOf, simple mapping, singleton
description: How monitors, jobs, and instance identity work: simple vs discovery/collect, multiInstance vs monoInstance, keys, conditionalCollection, and legacyTextParameters.

# Monitors and Jobs

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

A **monitor** defines how MetricsHub discovers and collects metrics for one type of component: `fan`, `disk`, `battery`, `enclosure`, `network`, etc. Each monitor produces **instances** — one per physical or logical component found — and each instance is exported as one OpenTelemetry Resource.

This page explains the job models (`simple` vs `discovery` + `collect`), instance identity (`keys`), collect modes (`multiInstance` vs `monoInstance`), the table of a mapping (`forEachRowOf`) and the simple mapping (no table, evaluated once), and two additional mapping features (`conditionalCollection`, `legacyTextParameters`).

## Monitor Anatomy

```yaml
monitors:
  <monitorType>:            # e.g. fan, disk, battery
    keys: [ id ]            # optional, default: [ id ]
    # removalDelay: 15m     # optional, default: 0; only when no inventory exists (see removalDelay)
    metrics: {}             # optional, monitor-level metric metadata overrides
    simple: {}              # EITHER a simple job...
    discovery: {}           # ...OR a discovery job
    collect: {}             #    plus a collect job
```

| Property | Required | Default | Description |
| --- | --- | --- | --- |
| `keys` | No | `[ id ]` | Attributes that uniquely identify each instance. See [Instance Identity](#instance-identity-keys). |
| `removalDelay` | No | `0` | How long an instance is kept after the last run that returned it: a duration (`30s`, `15m`, `1h`, `1d`) or a number of seconds. See [`removalDelay`](#removaldelay). |
| `metrics` | No | None | Metric metadata (unit, description, type) overriding connector-level definitions for this monitor. |
| `simple` | One of | None | Single job executed in both the discovery and collect phases. |
| `discovery` / `collect` | One of | None | Two-phase model: inventory runs less often, metric collection runs on every cycle. |

## Choosing a Job Model

| Situation | Use |
| --- | --- |
| One request returns attributes **and** metrics together (typical REST APIs, SQL queries) | `simple` |
| Inventory is expensive (full SNMP table walk, WMI enumeration) but metrics are cheap to fetch separately | `discovery` + `collect` |
| Collection requires running a command **per instance** (e.g. `smartctl -H /dev/sda`) | `discovery` + `collect` with `type: monoInstance` |
| The source that returns the metrics omits some instances (idle, disconnected, not reporting) | `discovery` (inventory) + `collect` (metrics): a row missing from a `collect` job never removes the instance |

> [!TIP]
> Prefer `simple` unless you have a concrete reason to split. A `simple` job is easier to read, and MetricsHub still runs it at both discovery and collect frequencies.

## The `simple` Job

One pipeline produces both attributes and metrics; each row of the table that `forEachRowOf` references creates (or refreshes) one instance and collects its metrics at the same time. With `forEachEntryOf`, each entry of an [object](objects.html) does the same. A mapping without `forEachRowOf` nor `forEachEntryOf` is a simple mapping: it maps the single instance of the monitor type instead (see [The Simple Mapping](#the-simple-mapping)).

Because the job runs on every collect, an instance that disappears is removed at the next collect, when a trusted run no longer returns it. See [When Instances Are Removed](#when-instances-are-removed).

```yaml
monitors:
  fan:
    simple:
      sources:
        fans:
          type: http
          path: /api/fans
          computes:
          - type: json2Table
            entryKey: /records
            properties: [ /id, /name, /status, /rpm ]
      mapping:
        forEachRowOf: ${source::fans}
        attributes:
          id: = $2
          name: = $3
        metrics:
          hw.status{hw.type="fan"}: = $4
          hw.fan.speed: = $5
```

## The `discovery` Job

Discovery inventories the components: it identifies instances and sets their **attributes** (identity, model, topology). It runs less often than collect.

An instance that disappears is removed at the next discovery cycle (every 30 collects by default, about 1 hour), when a trusted discovery run no longer returns it. The `collect` job never removes instances. See [When Instances Are Removed](#when-instances-are-removed).

```yaml
monitors:
  enclosure:
    discovery:
      sources:
        upsIdentity:
          type: snmpTable
          oid: 1.3.6.1.2.1.33.1.1
          selectColumns: [ 1, 2, 3, 5 ]
      mapping:
        forEachRowOf: ${source::upsIdentity}
        attributes:
          # A single UPS per agent. Its name ($4) can change or be empty: for display only
          id: UPS
          __display_id: = $4
          vendor: = $1
          model: = $2
          type: UPS
          name: '= "Enclosure: (" $1 " " $2 ")"'
```

Conventions observed across the connector library:

- `id` is the stable technical identifier (serial number, device index, WWN) — it must not change between cycles.
- `name` is the human-facing label, often texts and columns joined together: `= $1 " (" $2 ")"`.
- A value that starts with `=` is an AWK expression, evaluated for each row (`= $4` is the fourth column); any other value is a text, used as written (`UPS`). See [Mapping Expressions](references-and-expressions.html#mapping-expressions).
- `hw.parent.type` (and `hw.parent.id` when needed) attach the instance to its parent in the hardware topology; omit for top-level monitors like `enclosure`.
- Attributes starting with `__` (e.g. `__display_id`, `__device_type_option`) are internal: they are available to later jobs via `${attribute::...}` but are not exported.
- A discovery `mapping` may also set slowly-changing metrics (e.g. `hw.temperature.limit` thresholds) that do not need collection on every cycle.

## The `collect` Job

Collect gathers the frequently-changing metrics for the instances that discovery created. Its mode is selected with `type`:

```yaml
    collect:
      type: multiInstance   # or monoInstance
      sources: {}
      mapping: {}
```

When `type` is omitted, the engine defaults to **`monoInstance`**. Always declare it explicitly: an accidental `monoInstance` on a multi-instance monitor silently changes how (and how often) the job runs.

### `multiInstance`: one run for all instances

The job executes **once**; its final table must contain **one row per instance**. The `mapping` re-maps the key attributes (by default `id`) so the engine can match each row to the right discovered instance:

```yaml
monitors:
  logical_disk:
    discovery:
      # ... maps attributes including id: = $1
    collect:
      type: multiInstance
      sources:
        volumeStatus:
          type: commandLine
          commandLine: CHCP 437&&DISKPART.EXE /S ${file::listVolume.txt}
          computes:
          # ID;Status;Status
          - type: awk
            script: ${file::diskPart.awk}
            output: table
            variables:
              collect: 1
          - type: translate
            column: 2
            translationTable: ${translation::LogicalDiskTranslationTable}
      mapping:
        forEachRowOf: ${source::volumeStatus}
        attributes:
          id: = $1            # matches rows to instances discovered with the same id
        metrics:
          hw.status{hw.type="logical_disk"}: = $2
        legacyTextParameters:
          StatusInformation: = $3
```

Rows whose key values match no discovered instance are ignored; instances with no matching row simply get no new metric values this cycle. A `multiInstance` collect whose mapping has no `forEachRowOf` nor `forEachEntryOf` reads no table and is evaluated once (see [A Simple Mapping in a `collect` Job](#a-simple-mapping-in-a-collect-job)).

### `monoInstance`: one run per instance

The job executes **once for each discovered instance**. Sources can inject that instance's attributes with `${attribute::<name>}` — this is the mode to use when collection requires a per-device command or request:

```yaml
monitors:
  physical_disk:
    discovery:
      # ... maps attributes including id (e.g. /dev/sda megaraid,00), __device (e.g. /dev/sda) and __device_type_option
    collect:
      type: monoInstance
      sources:
        smartHealth:
          type: commandLine
          commandLine: "/usr/sbin/smartctl -H ${attribute::__device} ${attribute::__device_type_option}"
          computes:
          # SMARTstatus;SMARTstatus
          - type: awk
            script: "${file::physical_disk_smart_health.awk}"
            output: table
          - type: translate
            column: 1
            translationTable: "${translation::PhysicalDiskPredictedFailureTranslationTable}"
      mapping:
        forEachRowOf: ${source::smartHealth}
        metrics:
          hw.status{hw.type="physical_disk", state="predicted_failure"}: = boolean($1)
```

Because the run is already bound to one instance, the mapping does not need to re-map `id`.

When the sources of the instance end in a text, write the mapping without `forEachRowOf`: it is evaluated once for each instance, on what the sources of that instance returned (see [A Simple Mapping in a `collect` Job](#a-simple-mapping-in-a-collect-job)). A [`prepare`](mapping-metrics-semconv.html#prepare) script then reads that text once and sets the variables that the values read, with no table to build:

```yaml
    collect:
      type: monoInstance
      sources:
        smart:
          type: commandLine
          commandLine: "/usr/sbin/smartctl -H -A ${attribute::__device} ${attribute::__device_type_option}"
      mapping:
        prepare:
          input: ${source::smart}
          script: |
            /overall-health/ { failure = ($NF != "PASSED") }
            $2 == "Reallocated_Sector_Ct" { errors = $10 }
        metrics:
          hw.status{hw.type="physical_disk", state="predicted_failure"}: = failure
          hw.errors{hw.type="physical_disk"}: = errors
```

> [!WARNING]
> `monoInstance` multiplies the number of requests by the number of instances. Keep the per-instance sources minimal, and prefer `multiInstance` whenever a single bulk query can return all instances at once.

## The Simple Mapping

A mapping reads a table, the entries of an object, or none of them:

- With `forEachRowOf`, the mapping reads the table of the source that `forEachRowOf` references, and is evaluated on each row: one instance per row in a `discovery` or `simple` job, one update per row in a `multiInstance` collect. See [`forEachRowOf`](mapping-metrics-semconv.html#foreachrowof).
- With `forEachEntryOf`, the mapping is evaluated in the same way on each entry of an [object](objects.html#map-the-entries-foreachentryof).
- Without `forEachRowOf` nor `forEachEntryOf`, the mapping is a **simple mapping**. It reads no table and is evaluated once, on a row without any cell. Its values read no column: constants, references to sources that end in a text, and expressions on names (a text source, an object, the variables of `prepare`), see [Strict Content Types](design-principles.html#strict-content-types). Use it for a component that the resource has once, with no table of instances.

```yaml
monitors:
  memory:
    simple:
      sources:
        memoryLimit:
          # any source that ends in a text
        vendor:
          # any source that ends in a text
      mapping:
        attributes:
          vendor: ${source::vendor}
        metrics:
          system.memory.limit: ${source::memoryLimit}
```

- A value is written like any mapping value that reads no column: a constant, a `${source::<text source>}` reference, a text that holds references (`Settings of ${source::vendor}`), or an `=` expression that reads names (`= boolean(flag)`): the constants, the connector variables, the sources of the job and the variables of [`prepare`](mapping-metrics-semconv.html#prepare). References are resolved when the job runs.
- A simple mapping has no column. A text value that holds `$1` or `$0` does not load (`COLUMN_IN_SIMPLE_MAPPING`). The expression `= $1` is the empty text, and a WARN in the log says so (`reads column 1 of a row of 0 cells: the value is empty`) at each evaluation of the mapping: once per run of the job, and once per instance in a `monoInstance` collect.
- A value that is exactly one `${source::...}` reference is the text of that source as is. A device text such as `Refresh rate(Hz)`, `costs $15` or `$3` stays what it is. This holds in every mapping, with or without `forEachRowOf`.
- When several values come out of one text, a [`prepare`](mapping-metrics-semconv.html#prepare) script reads that text once, and the values read the variables it sets.
- When a table lists the values by name (a status report, one row per variable: `Uptime;86400`), end its source with [`toMap`](computes/to-map.html), and each value reads its own: `= status["Uptime"]`. See [Read Named Values by Name](design-principles.html#10-read-named-values-by-name).

### A Singleton Without Key Attributes

A monitor type is a singleton for the connector when the mapping that **creates** its instances is simple: the mapping of its `simple` job, or of its `discovery` job. It has one instance, which the engine identifies by the connector and the monitor type only. It has no key attributes:

- The default `keys` (`[ id ]`) do not apply, and the monitor does not load when it writes `keys` (`KEYS_WITH_SIMPLE_MAPPING`).
- The attributes are the connector developer's choice: `id`, `hw.id`, `name`, or none at all. They are exported on the instance but never used to find or to create it: an attribute whose text changes between runs leaves the same instance. A mapping that writes metrics only is valid:

  ```yaml
  monitors:
    license:
      simple:
        mapping:
          metrics:
            license.count: 1
  ```

- The `collect` mapping does not decide: a monitor whose `discovery` mapping has `forEachRowOf` has one instance per row, whatever its `collect` mapping is.

A singleton works in every job, and can have any collect:

- In a `simple` or a `discovery` job, the simple mapping creates the instance at the first run and refreshes it at the next.
- A `monoInstance` collect runs once for the instance. Its mapping sets the metrics of that instance from the sources of that run, and its sources can read the instance's attributes with `${attribute::...}`.
- A `multiInstance` collect sets the metrics of the instance directly, without matching any attribute. It sets none until the discovery has created it.
- A `collect` mapping of a singleton that has `forEachRowOf` reads the first row of its table only.

Other monitors find a parent by its `id` attribute: a child's `hw.parent.id` must match it. A singleton that is the parent of other instances writes `id` (`id: memory`, for instance). Without `id`, it cannot be a parent, and MetricsHub shows the instance under its internal identifier, made of the connector and the monitor type.

### A Simple Mapping in a `collect` Job

A `discovery` whose mapping has `forEachRowOf` creates one instance per row. Its `collect` mapping can be simple, without `forEachRowOf`:

- In a `monoInstance` collect, the mapping is evaluated once per instance, on what the sources of that instance returned. This is the natural place for [`prepare`](mapping-metrics-semconv.html#prepare): one text per instance, read once.
- In a `multiInstance` collect, the mapping is evaluated once, for the one instance that its key attributes designate. A mapping that gives no key attribute updates no instance.

```yaml
monitors:
  temperature:
    discovery:
      sources:
        sensors:
          # any source that ends in a table: one row per sensor
      mapping:
        forEachRowOf: ${source::sensors}
        attributes:
          id: = $1
    collect:
      type: monoInstance
      sources:
        reading:
          # any source that ends in a text, run for each sensor with ${attribute::id}
      mapping:
        metrics:
          hw.temperature: ${source::reading}
```

### A Text That Fails

A referenced text source that returns nothing, or that fails with [`continueOnFailure: true`](sources/index.html#continueonfailure), gives an empty attribute value, and the metric that reads it is not collected at that run. The instance still exists and is the same one. So does a text of another job or of `beforeAll` that failed. Without `continueOnFailure`, a failed source of the job stops it before the mapping: at the first run, the instance is not created; later, it stays without new values for that run.

### Load Errors

The connector does not load, and neither do the `monitors` of a resource in `metricshub.yaml`, when a mapping breaks one of these rules (see [Rules and Hints](design-principles.html#rules-and-hints)):

| Rule | Hint | Rejected for |
| --- | --- | --- |
| `NOT_A_REFERENCE` | reference a source, a static source holds a hard-coded table | A `forEachRowOf`, or the `input` of a `prepare`, that is anything but exactly one `${source::...}` reference: a bare name (`forEachRowOf: disks`), for instance. |
| `UNRESOLVED_REFERENCE` | reference an existing source | A `forEachRowOf`, the `input` of a `prepare` or a value that references a source the connector does not have. Also a `forEachRowOf` that is not read because its key, `mapping` or the job above it is written in another letter case (`foreachrowof`): write the keys as documented. |
| `OBJECT_EXPECTED`, `OBJECT_FEEDS_TABLE` | see [Rules and Hints](design-principles.html#rules-and-hints) | A `forEachEntryOf` that references a text or a table, and a `forEachRowOf` that references an object. |
| `COLUMN_IN_ENTRY_MAPPING` | read the entry in an expression: = entry["name"] | A text value of a [`forEachEntryOf`](mapping-metrics-semconv.html#foreachentryof) mapping that holds a column. |
| `INVALID_EXPRESSION`, `INVALID_ENTRIES` | see [Rules and Hints](design-principles.html#rules-and-hints) | A `where`, `entries` or `entryAs` that cannot be used as written. |
| `TEXT_FEEDS_TABLE` | write a toTable, output: table on an awk or snmpGet source, or neither forEachRowOf nor source | A `forEachRowOf` that references a source that ends in a text. |
| `COLUMN_IN_SIMPLE_MAPPING` | write forEachRowOf, or reference a text source | A text value of a simple mapping, not an `=` expression, that holds a column: `$1` or `$0` anywhere in the value (`$$` escapes a literal `$`). |
| `KEYS_WITH_SIMPLE_MAPPING` | remove the keys, or write forEachRowOf | `keys` on a monitor whose instances a simple mapping creates. |
| `TABLE_INTERPOLATED` | interpolate a text | A value that references a source that ends in a table. Write a `toText` in that source, or read the table with `forEachRowOf`. |
| `TABLE_MAPPING_WITHOUT_SOURCE` | write forEachRowOf, or remove the type | A mapping that writes the legacy `type: table` without `forEachRowOf` nor `source` (see [Legacy Spelling](mapping-metrics-semconv.html#legacy-spelling)). |
| `SOURCE_IN_SIMPLE_MAPPING` | remove the type | A mapping that writes the legacy `type: simple` with a `forEachRowOf` or a `source`. |

A mapping that writes both `forEachRowOf` and the legacy `source` does not load either: the connector file cannot be read (`monitors.memory.simple.mapping sets both forEachRowOf and source: write forEachRowOf alone`). Neither does a legacy `type` other than `table` and `simple`.

```text
Connector MyConnector - Content type check: COLUMN_IN_SIMPLE_MAPPING in none at monitors.memory.simple.mapping.attributes.vendor: expected a constant or a text source, actual a column (write forEachRowOf, or reference a text source)
```

The `prepare` script and the `=` expressions are AWK: MetricsHub does not check them when it loads the connector (see [A Failed Script](mapping-metrics-semconv.html#a-failed-script)), except the `where` of a mapping.

## Instance Identity: `keys`

`keys` (monitor level, default `[ id ]`) defines which attributes uniquely identify an instance (a singleton has no key attributes, see [A Singleton Without Key Attributes](#a-singleton-without-key-attributes)). The engine uses it to:

- match `multiInstance` collect rows to discovered instances
- recognize the same instance across discovery cycles (instead of creating duplicates)

Use several keys when one attribute is not unique by itself:

```yaml
monitors:
  db_session:
    keys: [ db.user.name, db.server.application_name ]
```

Every attribute listed in `keys` must be mapped in the discovery (or `simple`) `mapping.attributes`, and re-mapped in a `multiInstance` collect `mapping.attributes`.

### When Instances Are Removed

A `discovery` or `simple` job removes the instances it no longer returns. At the end of each **trusted** run, the engine removes the instances of the job's monitor type, created by this connector, that the run did not create or refresh:

| Job | An instance that disappears is removed |
| --- | --- |
| `simple` | at the next collect |
| `discovery` | at the next discovery cycle (every 30 collects by default, about 1 hour) |
| `collect` | never: a missing row only leaves the instance without new values |

A run is trusted only when all of these hold:

- **Every source answered.** A source that [fails](sources/index.html#continueonfailure) has not answered, even with `continueOnFailure: true`, nor has an `executeForEachEntryOf` that skipped a failed entry. A source that had data and comes back empty is retried once; if it is still empty, it has not answered for this run. This only covers the run in which the source first comes back empty: the next run finds no previous data, does not retry, and counts the empty result as answered. Sources read through `${source::...}` references (from `beforeAll` or another job) count too: one that did not answer the last time it ran makes the job untrusted.
- **At least one instance was mapped.** A job whose table is empty, or whose rows all lack the `keys` attributes, removes nothing. Neither does a job whose [`prepare`](mapping-metrics-semconv.html#a-failed-script) script failed: it maps nothing.
- **The connector status is OK.**
- **The run finished in time**: no job timeout (`jobTimeout`), no interruption, and every job of the parallel pool completed.
- **No source is incremental**: a job that reads an [`eventLog`](sources/event-log.html) source, an [`ipmiSel`](sources/ipmi-sel.html) source, a [`readFile`](sources/read-file.html) source with `log: true` or a [`listFiles`](sources/list-files.html) source with `modifiedSince: lastPoll`, directly, through the `forEachRowOf` or the `prepare` input of its mapping, or through source references, never removes its instances. These sources return only what is new, so a missing row does not mean a missing entity. Map the instances in another job, from a source that lists the entities: the files of a [`listFiles`](sources/list-files.html) source, for instance, while the job that reads the new lines counts them on one instance.

Otherwise the run only creates and refreshes instances, as before: a source that has just stopped answering, a job that maps nothing, a failing or stopped connector, or a timed-out run never removes anything. Neither does a monitor type excluded from the resource's monitors, since its job does not run.

A source that keeps failing is covered at every run, but one that stays empty is only covered for one run. From the next run, it counts as answered: if the job still maps other rows (from another source of a [`tableUnion`](sources/table-union.html), for example), the instances built from the rows of that source are removed. When a source can stay empty for long, keep the rows of the instances with a left join ([`joinType: left`](sources/table-join.html#choosing-the-join-type)), or set [`removalDelay`](#removaldelay).

These instances are never removed:

- the endpoint host
- the `connector` monitors
- on connectors tagged `hardware`, the types that take part in missing-device detection: `battery`, `blade`, `cpu`, `disk_controller`, `enclosure`, `fan`, `gpu`, `memory`, `network`, `other_device`, `physical_disk`, `power_supply`, `robotics`, `tape_drive`. A vanished instance of these types is kept and reported missing (`hw.status{hw.type="<type>", state="present"}` = `0`). The other types of a `hardware` connector (`temperature`, `voltage`, `led`, `lun`, `logical_disk`, `vm`, ...) are removed like any other.

What this means for connector authors:

- The rules above only catch whole failures. A row dropped for any other reason looks exactly like an entity that disappeared, and its instance is removed: a filter on a state or a value, an inner `tableJoin` against a source that misses some entities, a fan-out entry that answered without the entity. Build the rows that create the instances from an inventory: see [Build Instances from an Inventory](design-principles.html#9-build-instances-from-an-inventory).
- An unstable `id` no longer only duplicates instances: the old instance is removed and a new one is created at every run, which restarts its counters and `rate()` state.
- A removed instance is no longer exported; its series ends without a final data point. If the entity comes back, it is created again with fresh counters.

### `removalDelay`

`removalDelay` (monitor level, next to `keys`) keeps an instance for a given time after the last run that returned it:

```yaml
monitors:
  replication:
    keys: [ id ]
    removalDelay: 15m
    simple:
      # ...
```

- The value is a duration (`30s`, `15m`, `1h`, `1d`, or combined such as `1h30m`) or a number of seconds. The default `0` removes the instance at the first trusted run that misses it. A negative value is rejected when the connector is loaded.
- A trusted run removes the instance once the time since the last run that returned it exceeds the delay. The delay is wall-clock time, checked only at the end of a trusted run: a `discovery` job runs about once an hour by default, so a delay shorter than one discovery cycle keeps nothing. Use two discovery cycles or more (for example `2h`) to survive one missed cycle.
- It is inherited and can be overridden through [`extends`](reuse-and-configuration.html), and it is also available for the custom monitors of `metricshub.yaml`.

Use `removalDelay` only when no inventory exists: entities defined by their activity (sessions, connected replicas, running queries), or as a stopgap until the connector reads an inventory.

## Job Properties Reference

| Property | Jobs | Required | Description |
| --- | --- | --- | --- |
| `sources` | all | No | Named sources forming the job's table pipeline. See [Sources](sources/index.html). A [simple mapping](#the-simple-mapping) whose values are all constants needs none. |
| `mapping` | all | Yes | Turns each row of the table that its `forEachRowOf` references, or each entry of its `forEachEntryOf`, into an instance, its attributes and its metrics. Without them, it is evaluated once ([The Simple Mapping](#the-simple-mapping)). See [Mapping, Metrics, and Semconv](mapping-metrics-semconv.html). |
| `type` | `simple`, `collect` | No | `multiInstance` or `monoInstance`. When omitted on a `collect` job, defaults to `monoInstance` — declare it explicitly in new connectors. |
| `executionOrder` | all | No | Array of source names forcing a specific order. By default the engine runs a job's sources sequentially, ordered by their `${source::...}` dependencies; use `executionOrder` only when a dependency is invisible to the engine, and list **every** source of the job. |

## Additional Mapping Features

### `conditionalCollection`

Only collect a metric when the referenced value is non-empty — typical when a device reports some sensors or counters only under certain conditions.

Declare it in the **`discovery`** (or `simple`) mapping: the availability check happens while discovering the instance, so the engine knows which metrics to collect for it. The metric's actual value stays in the `collect` mapping:

```yaml
    discovery:
      mapping:
        forEachRowOf: ${source::disks}
        attributes:
          id: = $1
        metrics:
          hw.physical_disk.size: = $6
        conditionalCollection:
          hw.errors{hw.type="physical_disk"}: = $9   # collect hw.errors only for disks reporting an error counter
    collect:
      type: multiInstance
      mapping:
        forEachRowOf: ${source::diskCounters}
        attributes:
          id: = $1
        metrics:
          hw.errors{hw.type="physical_disk"}: = $9
```

See [WinStorageSpaces](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/WinStorageSpaces/WinStorageSpaces.yaml) for a real two-phase example, or [Ipmi-header](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/ipmi/Ipmi-header.yaml) (the monitors shared by LinuxIpmiTool and WmiIpmi) for the `simple`-job form.

### `legacyTextParameters`

Free-text values attached to the instance, inherited from the legacy hardware connector model — most commonly `StatusInformation`, the human-readable explanation of the current status. Declared in the **`collect`** (or `simple`) mapping, alongside the metrics it explains:

```yaml
mapping:
  forEachRowOf: ${source::batteries}
  metrics:
    hw.status{hw.type="battery"}: = $2
  legacyTextParameters:
    StatusInformation: = $3
```

Use it for status detail text only; anything numeric or enumerable belongs in `metrics` or `attributes`.

## Common Mistakes

- Omitting `type` on the `collect` job of a multi-instance monitor — the engine then defaults to `monoInstance`, silently changing the execution model. State `multiInstance` or `monoInstance` explicitly.
- Forgetting to re-map `id` (or the other `keys`) in a `multiInstance` collect mapping, so no row matches any instance and no metric is ever collected.
- Writing a bare name in `forEachRowOf` (`forEachRowOf: disks`): it takes a reference, `${source::disks}`, and the connector does not load (`NOT_A_REFERENCE`). A source is read by its bare name only in AWK.
- Forgetting `forEachRowOf` on a mapping that reads columns: the mapping is then simple, a text value that holds `$1` does not load (`COLUMN_IN_SIMPLE_MAPPING`), and `= $1` is empty. In a `simple` or `discovery` job, the monitor becomes a singleton.
- Writing `keys` on a monitor whose `simple` or `discovery` mapping has no `forEachRowOf`: the connector does not load (`KEYS_WITH_SIMPLE_MAPPING`).
- Computing a mean in a `prepare` script from a field that may not be a number (`total += $2; count++` on a line whose second field is `N/A`): the text counts as 0, and the value reports a false number. Guard that rule (see [Numbers](mapping-metrics-semconv.html#numbers)). A sum or a counter needs no guard.
- Mapping an unstable value (rotating index, display label) as `id`, which creates a new instance at every discovery cycle (the previous one is removed, so its counters restart every time).
- Using `monoInstance` with expensive sources on monitors that can have dozens of instances.
- Putting heavy inventory work in `collect` instead of `discovery` — collect runs on every cycle.
- Filtering on a state or a value (`Enabled` only, `up` only, non-zero readings only, `virsh list` without `--all`) in a `discovery` or `simple` job. The instance is removed as soon as its state changes, which hides the very failure the state should report. Keep every row and map the state.
- Joining the inventory with an inner `tableJoin` (`joinType: inner`) against a per-entity or optional source: an entity missing from the right table is removed. Keep the inventory on the left of a `joinType: left` join, with `rightColumns`.

## Community Examples

- [GenericUPS](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/GenericUPS/GenericUPS.yaml) — two-phase monitors with `multiInstance` collect, translations, and `legacyTextParameters`
- [DiskPart](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/DiskPart/DiskPart.yaml) — `multiInstance` collect re-mapping `id`
- [SmartMonLinux](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/SmartMonLinux/SmartMonLinux.yaml) — `monoInstance` collect with `${attribute::...}` per-instance commands
- [PostgreSQL](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/database/PostgreSQL/PostgreSQL.yaml) — multi-attribute `keys`

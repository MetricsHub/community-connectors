keywords: connector structure, yaml structure, connector schema, connector anatomy
description: Full connector YAML anatomy with top-level sections, responsibilities, and recommended ordering for maintainable MetricsHub connectors.

# Connector Structure

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

Use this page as the authoritative map of connector YAML sections.

## Top-Level Sections

```yaml
extends: []
constants: {}

connector: {}

metrics: {}
beforeAll: {}
monitors: {}
tools: {}
translations: {}
afterAll: {}
```

## How MetricsHub Executes This YAML

This YAML is compiled when the project is built, shipped with MetricsHub, and loaded by the runtime.

For one configured resource, MetricsHub uses the sections in this order:

1. Detection phase: `connector.detection` decides whether the connector applies to the resource.
2. Discovery phase: `beforeAll`, then every monitor `discovery` job or `simple` job, then `afterAll`.
3. Collect phase: `beforeAll`, then every monitor `collect` job or `simple` job, then `afterAll`.

Discovery runs less often and is the right place for heavy inventory work. Collect runs repeatedly and should stay lightweight. Monitor jobs within discovery and collect can run in parallel.

## Section Responsibilities

| Section | Required | Purpose |
| --- | --- | --- |
| `extends` | No | Reuse shared semconv/header connectors. |
| `constants` | No | Reusable literals and flags. |
| `connector` | Yes | Identity, metadata, detection, variables. |
| `metrics` | No | Metric metadata defaults used by mappings. |
| `beforeAll` | No | Shared setup/login/prefetch sources executed before monitor jobs in discovery and collect phases. |
| `monitors` | Yes | Discovery/collection logic and mappings executed after the connector has passed detection. |
| `tools` | No | Operations an AI assistant can run on the host through the MetricsHub MCP server: sources, computes and a result table, no monitor. |
| `translations` | No | Central status/code translation tables. |
| `afterAll` | No | Cleanup/logout sources executed after monitor jobs in discovery and collect phases. |

`extends`, `constants`, `connector.variables` and `translations` are covered in depth in [Reuse and Configuration](reuse-and-configuration.html).

## `connector` Object (Core Metadata)

```yaml
connector:
  displayName: Example Device (SNMP)
  platforms:
  - SNMP
  - VendorX
  reliesOn: SNMP
  version: 1.0
  information: "Monitor Example devices through SNMP: ..."
  variables: {}
  detection: {}
  healthChecks: {}
```

| Property       | Required    | Notes                                                                |
| -------------- | ----------- | -------------------------------------------------------------------- |
| `displayName`  | Yes         | Human-facing connector name.                                         |
| `platforms`    | Yes         | Platform grouping used in generated docs.                            |
| `reliesOn`     | Recommended | Main instrumentation layer.                                          |
| `version`      | Recommended | Connector version.                                                   |
| `information`  | Yes         | Short description, see [Connector Documentation](documentation.html). |
| `variables`    | No          | Optional defaults configurable by users.                             |
| `detection`    | Yes         | Criteria used to select connector.                                   |
| `healthChecks` | No          | Lightweight health checks used for periodic connector re-validation. |

## `detection` Object

```yaml
detection:
  appliesTo: [ Network ]
  supersedes: [ LegacyConnector ]
  criteria:
  - type: snmpGetNext
    oid: 1.3.6.1.2.1.2.2.1
```

## `healthChecks` Object

```yaml
healthChecks:
- type: http
  method: GET
  path: /redfish/v1/
  expectedResult: ILO [5]
  errorMessage: Not an HP iLO 5
```

At each collect, the re-validation of the connector runs its `healthChecks` instead of its detection criteria. A connector with health checks that verifies the credentials therefore flags a health check with `authenticationCheck: true`, or its authentication series is refreshed only at detection; see [Authentication Check](detection/http.html#authentication-check).

## `monitors` Object

Each monitor can define either:

- `simple` job (single workflow executed in both discovery and collect), or
- `discovery` + `collect` jobs (two-phase workflow)

```yaml
monitors:
  network:
    keys: [ id ]
    # removalDelay: 15m     # optional, default: 0; only when no inventory exists (see removalDelay)
    simple:
      type: multiInstance
      sources: {}
      mapping: {}
```

> [!TIP]
> Prefer `simple` unless you need a true two-phase model with separate discovery semantics.

See [Monitors and Jobs](monitors-and-jobs.html) for the complete job model: `discovery`/`collect` splits, `multiInstance` vs `monoInstance`, instance identity (`keys`), instance removal (`removalDelay`), `conditionalCollection`, and `legacyTextParameters`.

## Table Data Model (Important)

Connector pipelines are table-based, except for JSON and XML: the document of a REST API stays an [object](objects.html), read by name, and each of its entries becomes an instance as a row does.

- A source typically outputs rows and columns. Some sources (`commandLine`, `http`, `readFile`, `ipmi`, and `snmpGet` and `awk` without `output: table`) output text, which a compute turns into a table (see the [content types](computes/index.html#content-types)).
- Computes generally transform rows/columns.
- Mapping expects a table (or the entries of an [object](objects.html)) and uses column references (`$1`, `$2`, ...). The exception is the simple mapping, a mapping without `forEachRowOf` nor `forEachEntryOf`: it is evaluated once, and its values read no column (see [The Simple Mapping](monitors-and-jobs.html#the-simple-mapping)).

Internally, a table is represented as `List<List<String>>`. The example below shows the same data in its internal form and as a logical table:

> [!TABS]
>
> - <span class="fa-solid fa-table-list"></span> Table
>
>   | $1 | $2 | $3 | $4 |
>   | --- | --- | --- | --- |
>   | eth0 | Uplink 1 | ok | 1000000000 |
>   | eth1 | Uplink 2 | degraded | 1000000000 |
>
> - <span class="fa-solid fa-code"></span> Internal
>
>   ```json
>   [
>     ["eth0", "Uplink 1", "ok", "1000000000"],
>     ["eth1", "Uplink 2", "degraded", "1000000000"]
>   ]
>   ```

Where a text is expected, a table is written as described in [Serialization Details](sources/index.html#serialization-details-you-must-know). Only a conversion (`toTable`, `json2Table`, `xml2Csv`, an `awk` with `output: table`) turns text back into a table: a `;` that a compute writes into a cell stays in that cell.

## `mapping` Block Inside Jobs

`mapping` is the bridge between a source table and exported telemetry. `forEachRowOf` references the table: each of its rows represents one monitor instance. `forEachEntryOf` does the same for the entries of an [object](objects.html). A mapping without them is simple: it reads no table and, in a `simple` or `discovery` job, represents the single instance of its monitor type (see [The Simple Mapping](monitors-and-jobs.html#the-simple-mapping)). That instance is exported as one OpenTelemetry Resource, with attributes from `attributes` and metrics from `metrics`.

```yaml
mapping:
  forEachRowOf: ${source::ports}
  attributes:
    id: = $1
    name: = $2
  metrics:
    hw.status{hw.type="network"}: = $3
    hw.network.io{direction="receive"}: = $4
  conditionalCollection:
    hw.network.io{direction="receive"}: = $4
```

A mapping value is a text, used as written, or an AWK expression when it starts with `=` (see [Mapping Expressions](references-and-expressions.html#mapping-expressions)). A mapping can also run an AWK program before its values, and read its variables in them (see [`prepare`](mapping-metrics-semconv.html#prepare)).

## Recommended Ordering in Real Files

1. `extends`
2. `constants`
3. `connector`
4. optional `metrics`
5. optional `beforeAll`
6. `monitors`
7. optional `tools`
8. optional `translations`
9. optional `afterAll`

This ordering improves review speed and consistency.

## Common Mistakes

- mixing monitor-specific constants into global section without reuse
- creating multiple near-identical sources instead of branching from `copy`
- writing mapping before normalizing values in computes

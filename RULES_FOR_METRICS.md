# Rules for Metric and Attribute Naming

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## Purpose and source of truth

This document defines the metric naming and modeling rules for MetricsHub connectors. This file is maintained in `MetricsHub/community-connectors` and applies to Community and Enterprise connectors. Other repositories link to this file rather than keep their own copy: enterprise-connectors links to it, and its own catalog lists only the Enterprise signatures.

All connectors:

- MUST reuse an established MetricsHub metric signature from the catalog ([METRICS.md](METRICS.md)) before introducing a new one.
- MUST check the [OpenTelemetry semantic conventions](https://opentelemetry.io/docs/specs/semconv/) for the concept and preserve their meaning whenever a convention exists.
- MUST preserve an established MetricsHub representation when it deliberately differs from OpenTelemetry for engine or compatibility reasons.
- MUST extend conventions consistently, using attributes for dimensions rather than multiplying metric names.
- MUST NOT copy raw names from a MIB, REST payload, SQL column, or vendor document into the metric namespace.

The catalog lists the metric names and literal attribute sets of the Community connectors and of the shared semconv dictionaries; Enterprise connectors also check the catalog of their own repository. A catalog entry proves that a signature exists; it does not override the rules on semantics, metadata, or legacy names.

## 1. One lookup workflow

Use this order everywhere:

1. Identify what is measured and which domain owns it.
2. Search [METRICS.md](METRICS.md), the dictionaries in `src/main/connector/semconv/`, and comparable connectors for an established representation.
3. Check OpenTelemetry for the concept, its semantic meaning, unit, and attributes.
4. Reuse the established MetricsHub signature when one exists. Do not rename its attributes merely to make it look closer to a newer OpenTelemetry convention. When Community and Enterprise connectors already encode the same dimension of a metric family with different attribute keys, use the Community key; the Enterprise catalog lists the other variant as Legacy. Once the keys differ, every value of the other key is Legacy, including values that only that edition uses. A value that only one edition uses under the same key (such as `hw.type="lb_server"`) is not a divergence; a different spelling of the same value (Enterprise `system.cpu.state="iowait"` versus Community `io_wait`) is, and the Enterprise spelling is Legacy.
5. If MetricsHub has no established equivalent and OpenTelemetry defines the measurement, use the OpenTelemetry metric name, semantics, unit, and compatible attributes.
6. Otherwise, reuse an established MetricsHub measurement pattern and model variants as attributes. Add local metric metadata only when no inherited semconv dictionary defines the name.

Entries under **Legacy signatures -- do not reuse** in `METRICS.md` are migration references, not precedents. Never copy them into a new mapping. Connectors that already emit a legacy signature remain valid until they are migrated.

When MetricsHub and OpenTelemetry differ, document the divergence in the connector or semantic-convention change. An established MetricsHub representation required by the engine, dashboards, alert rules, or backward compatibility takes precedence over a newer OpenTelemetry spelling.

## 2. Domains

Metric names use a structured namespace:

```text
<domain>[.<component>].<measurement>
```

Examples include `hw.temperature`, `system.cpu.utilization`, `db.server.connections`, and `storage.io`. Avoid nesting deeper than domain, component, and measurement unless a vendor or subsystem segment is structurally required. When a vendor or product segment is required, place it after the domain (and component), never at the root: for example `db.server.mariadb.galera_replication.*`, `db.server.oracle.tablespace.usage`, or the Enterprise `firewall.palo_alto.vsys.sessions`.

| Domain | Scope |
| --- | --- |
| `hw` | Physical component inventory, health, sensors, and device-level counters |
| `system` | Operating-system resources and counters |
| `process` | Individual process metrics |
| `db` | Database instances and their logical resources |
| `storage` | Storage arrays, pools, volumes, and storage services |
| `http`, `tcp`, `udp`, `ssl`, `firewall` | Network services and appliances |
| `k8s`, `openshift` | Kubernetes and OpenShift resources |
| `gen_ai` | Generative-AI inference servers |
| `service`, `lb_server` | Logical services and load-balancer backends |
| `policy` | Load-balancer and ADC policy counters |
| `ibmi`, `snmp_engine` | IBM i systems and the SNMP engine (Enterprise roots kept for compatibility) |

`service`, `lb_server`, and `policy` are established specialized roots used by Enterprise connectors for logical services, load-balancer backends, and ADC policies: reuse their established signatures first, and request model review for a new measurement. `ibmi` and `snmp_engine` are Enterprise roots kept for compatibility: do not extend them. Do not create a new root domain without model review.

Reserved and never mapped directly by a connector: `metricshub.*` and `hw.host.*`, which MetricsHub computes. The one exception is `metricshub.host.observed: 1`, which a connector maps on a monitor that stands for a separate host observed through a management API and carries its own `host.name` (the Enterprise HPESynergy and OpenShift connectors). Map `hw.vm.power_ratio` or `hw.power{hw.type="vm"}` only when the platform reports the real value; see [Virtual Machine Power](https://metricshub.org/community-connectors/develop/mapping-metrics-semconv.html) in the Connector Developer Guide.

Never mix domains. In particular:

- Physical NIC inventory, health, link state, and hardware counters use `hw.network.*`; operating-system interface traffic and errors use `system.network.*`.
- Physical-disk inventory and health use `hw.physical_disk.*`; operating-system block-device activity uses `system.disk.*`; array capacity and performance use `storage.*`.
- A process is modeled with `process.*`, not `system.*`.

The connector family decides which side of the hardware/system boundary applies. A hardware connector under `src/main/connector/hardware/`, inheriting `semconv/Hardware` and reporting `hw.status`, uses `hw.network.*`, `hw.physical_disk.*`, and `hw.errors`; the direction key still depends on the exact metric family. For example, `hw.network.io` and `hw.network.packets` use bare `direction`, `hw.network.dropped` uses `network.io.direction`, and SmartMonLinux physical-disk `hw.errors` uses `disk.io.direction`. An operating-system connector under `src/main/connector/system/`, inheriting `semconv/System`, uses `system.network.*` with `network.io.direction` and `system.disk.*` with `disk.io.direction`. Do not emit the same series in both domains from one connector (for example per-interface traffic as both `hw.network.io` and `system.network.io`); an appliance-wide total that has no hardware equivalent may stay in `system.network.*`. Host-wide process counts use `system.processes.*`; metrics for one process use `process.*`.

## 3. Attributes model dimensions

Metric names describe what is measured. Attributes describe direction, state, type, protocol, severity, cache outcome, or another dimension.

Wrong:

```text
system.disk.read.bytes
system.disk.write.bytes
```

Correct:

```text
system.disk.io{disk.io.direction="read"}
system.disk.io{disk.io.direction="write"}
```

Common dimensions include:

- direction: `read`, `write`, `receive`, `transmit`;
- state: `used`, `free`, `reserved`, `cached`, `idle`;
- component type: `physical_disk`, `gpu`, `controller`;
- protocol: `tcp`, `udp`, `nfs_v4`;
- threshold type (`limit_type`): `high.degraded`, `high.critical`, `low.degraded`, and `low.critical` for directional thresholds such as temperature, voltage, fan speed, and power; `degraded` and `critical` for error-count or ratio thresholds; `max` for a design maximum such as `hw.cpu.speed.limit`; `hard` and `soft` for resource limits such as the Enterprise `db.server.oracle.resource.limit`; `quota_hard` and `quota_soft` for file-system quotas on `storage.limit` (never on `storage.usage` in a new mapping);
- cache result: `hit`, `miss`.

Use the attribute key already established for that metric family. MetricsHub has intentional historical divergences from OpenTelemetry:

- `limit_type` is a bare key used by the engine for thresholds.
- Existing signatures may use bare compatibility keys such as `direction`, `state`, `limit_type`, `task`, and `protocol`, or family-specific keys such as `disk.io.direction` and `network.io.direction`.
- Hardware status uses `hw.type` to identify the component family.
- Error classification uses `error.type`, including on `hw.errors`; do not introduce `hw.error.type`. Existing Enterprise hardware mappings that classify `hw.errors` or `hw.gpu.memory.row_remap.count` with `hw.error.type` keep it until a coordinated migration; the Enterprise catalog lists those signatures as Legacy.

New attributes use dotted lowercase snake_case notation (`<domain>.<name>`). Preserve an established bare key where compatibility requires it, but do not introduce a new bare attribute when an appropriate existing or dotted attribute is available.

| Dimension | Established MetricsHub key |
| --- | --- |
| Hardware/network direction | `direction` on `hw.network.io`, `hw.network.packets`, `hw.gpu.io`, and another hardware or `firewall.*` signature only where an established signature uses it |
| Dropped/system network direction | `network.io.direction` on `hw.network.dropped`, `system.network.*`, and established `http.*`, `tcp.*`, `udp.*`, and `lb_server.*` signatures |
| Disk direction | `disk.io.direction` on SmartMonLinux physical-disk `hw.errors`, `system.disk.*`, and `process.disk.*` |
| Storage direction | `storage.io.direction` on `storage.*` |
| Paging direction | `system.paging.direction` (`in`, `out`) on `system.paging.*` |
| Database direction | `db.io.direction` on `db.server.*` |
| Threshold | `limit_type` |
| Hardware component | `hw.type` on the generic hardware families listed below |
| Error classification | `error.type` |

Do not rename an established key within the same metric family. For a new dimension, prefer the applicable OpenTelemetry attribute when it is compatible; otherwise follow the nearest catalog pattern.

### Known divergences from current OpenTelemetry names

MetricsHub predates several OpenTelemetry renames. Use the established MetricsHub representation because the engine, dashboards, and alert rules depend on it.

| MetricsHub representation | Current OpenTelemetry representation |
| --- | --- |
| `limit_type` | `hw.limit_type` |
| `state` on `hw.status` | `hw.state` |
| `direction` on `hw.network.io`, `hw.network.packets`, and `hw.gpu.io` | `network.io.direction` |
| `task` on `hw.gpu.utilization` | `hw.gpu.task` |
| `hw.memory.limit` | `hw.memory.size` |
| `system.cpu.state` on `system.cpu.*` (`db.server.cpu.time` already uses `cpu.mode`) | `cpu.mode` |
| `system.processes.count`, `system.processes.created` | `system.process.count`, `system.process.created` |
| `system.network.packets`, `system.network.dropped`, `system.network.connections` | `system.network.packet.count`, `system.network.packet.dropped`, `system.network.connection.count` |
| `db.server.*` | No server-side equivalent; OpenTelemetry defines `db.client.*` |

## 4. Hardware

Hardware metrics cover physical components such as CPUs, GPUs, memory modules, disks, fans, power supplies, batteries, enclosures, network interfaces, and tape devices.

| Pattern | Meaning |
| --- | --- |
| `hw.status{hw.type="..."}` | Component health; metadata declares `stateSet: [degraded, failed, ok]` |
| `hw.temperature` | A temperature sensor reading |
| `hw.temperature.limit{limit_type="..."}` | A directional severity threshold for that reading |
| `hw.heating_margin` | The degrees left before the component is too hot, for a sensor that reports a margin instead of a temperature |
| `hw.power` / `hw.power.limit` | Power and its capacity or threshold |
| `hw.errors` | Hardware error count, optionally classified by `error.type` |
| `hw.network.io` | Physical-interface traffic |

`hw.status` mappings must produce only `ok`, `degraded`, or `failed`. A translation (typically its `default:`) may produce `unknown`, in any letter case (as in `default: UNKNOWN`), for a vendor value that reports no health or means unknown: no state is then reported. Never produce `critical` or another undeclared value, which silently hides the failure. Existing tables that translate to `critical` (the Enterprise CitrixNetScalerREST and CiscoNexusSNMP connectors) lose the failure: translate those values to `failed` when the connector is next changed. Translate vendor values through a declared table whose reference resolves:

```yaml
monitors:
  fan:
    simple:
      sources:
        fans:
          # type, oid/query, selectColumns ...
          computes:
          - type: translate
            column: 2
            translationTable: ${translation::statusTranslation}
      mapping:
        forEachRowOf: ${source::fans}
        metrics:
          hw.status{hw.type="fan"}: = $2

translations:
  statusTranslation:
    "1": ok
    "2": degraded
    "3": failed
    default: failed
```

Map vendor critical or non-recoverable states to `failed`. Boolean conditions are separate series carrying `0` or `1`, such as `state="predicted_failure"`, `state="spare"` (physical disks), `state="needs_cleaning"` (tape drives), and `state="open"` (enclosure intrusion), for example `hw.status{hw.type="physical_disk",state="predicted_failure"}`. Do not map `state="present"` in a new mapping; MetricsHub supplies it.

Put `hw.type` on generic metrics shared by several component types (`hw.status`, `hw.errors`, `hw.energy`, `hw.power`, `hw.power.limit`, and `hw.power_state`). Do not put it on type-specific metrics such as `hw.temperature`, `hw.fan.speed`, or `hw.voltage`, whose names already identify the type. Existing signatures are kept as they are: the Enterprise `hw.gpu.clock` and `hw.gpu.clock.limit` use `hw.type` for the clock domain (`sm`, `memory`, `video`); do not extend that use.

Temperature is its own monitor type; do not label it as a fan:

```yaml
metrics:
  hw.temperature: = $2
  hw.temperature.limit{limit_type="high.critical"}: = $3
```

A thermal margin (`P1 Therm Margin`, for example) is not a temperature: never map it to `hw.temperature`, and do not give it a `hw.temperature.limit`. When the temperature of the same component has no limit, the margin can give it: the limit is the temperature plus the margin. Otherwise, map the margin to `hw.heating_margin` on the `temperature` monitor, as the number of degrees left: change the sign of a sensor that counts from a negative value up to 0. A sensor without data gives no margin, because a margin of 0 is a critical alert. The distance to a fan control threshold (Tcontrol) is not a heating margin, because this threshold is below the limit of the component: leave it out (`Cpu1 Margin` on Huawei and xFusion servers, for example). Do not compute a status from the margin: as for a temperature, alert rules detect that no margin is left. MetricsHub computes `hw.host.heating_margin` from both kinds of sensors.

Put sensor location and parent information in resource attributes; established signatures that carry `sensor_location` as a metric attribute, such as the Enterprise GPU temperatures, are kept unchanged. Use vendor attributes only when they identify a real vendor-specific dimension, and do not encode a vendor name in an `hw.*` metric name.

## 5. System and process

Use state and direction attributes instead of name variants:

```text
system.cpu.time{system.cpu.state="user"}
system.memory.usage{system.memory.state="used"}
system.disk.io{disk.io.direction="read"}
system.filesystem.usage{system.filesystem.state="free"}
```

Do not create `system.cpu.user_time`, `system.cpu.idle_percent`, or `system.disk.read.bytes`.

Process metrics remain under `process.*`, for example:

```text
process.cpu.time
process.cpu.utilization
process.memory.usage
process.thread.count
```

## 6. Databases

OpenTelemetry does not define the MetricsHub `db.server.*` metric family. It is a MetricsHub extension for the database instance rather than the host. Reuse the catalog and `semconv/Database.yaml` before creating a database metric.

Generic examples:

```text
db.server.connections
db.server.current_connections{db.connection.state="active"}
db.server.cache.operations{db.cache.state="hit"}
db.server.queries{db.query.state="slow"}
db.server.storage.io{db.io.direction="read"}
```

Use `db.server.<vendor>.*` only for functionality unique to that product, such as a replication subsystem that has no generic equivalent. Keep reusable measurements generic and put vendor-specific variants in attributes where possible. Never mirror a vendor counter such as `mysql_connections_total` as a root metric.

## 7. Storage and network services

Storage arrays and services use generic measurements plus `storage.type` and other established dimensions:

```text
storage.io{storage.io.direction="read",storage.type="volume"}
storage.operations{storage.io.direction="write",storage.type="pool"}
storage.usage{storage.provisioning.state="used",storage.type="volume"}
storage.status{storage.type="storage_system"}
```

Use a vendor attribute, not a vendor-rooted metric, for a product-specific storage kind:

```text
storage.io{netapp.storage.type="aggregate",storage.io.direction="read",storage.type="pool"}
```

The NetApp example comes from the Enterprise connector library, but the pattern applies to both editions. A vendor attribute refines the generic type and never replaces it: always retain `storage.type` (or `hw.type` on a generic hardware metric). In database metrics, a vendor attribute uses `db.<vendor>.<name>`; storage and hardware vendor attributes use an established `<vendor>[.<product>].<name>` namespace, such as `netapp.storage.type` or `cisco.nexus.type`.

MetricsHub network-service families are aligned with OpenTelemetry concepts but are not all OpenTelemetry metric names. These families are used by Enterprise connectors: reuse their established `http.*`, `tcp.*`, `udp.*`, `ssl.*`, and `firewall.*` signatures; do not infer a new name solely from an OpenTelemetry attribute example. Established keys include `http.method.type`, `protocol.version`, `network.io.direction`, and `tcp.method` on the corresponding families.

## 8. Kubernetes, OpenShift, and generative AI

`semconv/K8s.yaml` is the metadata source for the `k8s.*` and `openshift.*` metrics listed in the catalog. Preserve Kubernetes resource terminology and do not fold these metrics into `system.*`.

`gen_ai.server.*` is a MetricsHub extension for inference-server telemetry, used by Enterprise connectors. Reuse their established signatures and `gen_ai.*` attributes. Do not assume that use of the OpenTelemetry `gen_ai` namespace makes every such metric an OpenTelemetry standard metric. MetricsHub's `request_time`, `first_token_time`, and `inter_token_time` are cumulative-time counters, because OpenTelemetry's corresponding `request.duration`, `time_to_first_token`, and `time_per_output_token` metrics are histograms, which connectors cannot emit. For averages, divide `request_time` by `operations` and `first_token_time` by `first_outputs`; `inter_token_time` divided by `token_intervals` is the average time between engine outputs, which can hold several tokens, not the time per output token.

## 9. Metric metadata, units, and instrument types

Every emitted metric obtains metadata from an inherited semconv dictionary or, for a name no dictionary defines, a local `metrics:` entry:

```yaml
metrics:
  db.server.mysql.doublewrite_buffer.operations:
    description: The number of doublewrite operations that have been performed.
    type: Counter
    unit: "{operation}"
```

Metadata consists of `description`, `type`, and `unit`:

- Use `Gauge` for a point-in-time value.
- Use `Counter` for a monotonically increasing cumulative value.
- Use `UpDownCounter` for an additive value that may increase or decrease.
- Use a `stateSet` object for status metrics; the mapping and translations must emit only declared states, or `unknown` from a translation (see section 4).
- Use OpenTelemetry/UCUM units such as `By`, `s`, `Cel`, `W`, `J`, `Hz`, `rpm`, and `1`.
- Never encode the unit into the metric name.

Inherit `Hardware`, `System`, `Storage`, `Database`, or `K8s` metadata before declaring a local entry. A local declaration is appropriate only for a name missing from the dictionaries or for a documented override.

Convert vendor units, preferably in the mapping expression, for example with `= megaBit2Byte($n)`, `= mebiByte2Byte($n)`, `= megaHertz2Hertz($n)`, `= milliVolt2Volt($n)`, or `= percent2Ratio($n)`, or else with a `multiply` or `divide` compute in the source; see [Mapping Helper Functions](https://metricshub.org/community-connectors/develop/mapping-metrics-semconv.html) in the Connector Developer Guide. The `*.io`, `*.operations`, `*.operation_time`, `*.errors`, and `*.energy` families are cumulative counters: map a device's running total as-is. If the device reports only a per-second rate for a cumulative family, use `= fakeCounter($n)` instead of mapping the rate directly as a counter.

## 10. Limits, usage, utilization, and size

| Pattern | Meaning |
| --- | --- |
| `*.limit` | A capacity, design/link limit, or alert threshold. The kind of limit or threshold is given by `limit_type` (see section 3 for its values) |
| `*.usage` | An absolute amount (`By`, `W`, and so on), commonly split by a state such as `used`, `free`, `reserved`, or `cached`; in a new mapping, complementary states sum to the matching limit when they describe a full capacity |
| `*.utilization` | A ratio with unit `1`, normally between 0 and 1; it can exceed 1 when measured against a soft limit |
| `*.size` | Total size of an item, such as `hw.physical_disk.size`, `system.file.size`, or `storage.size`. In a new mapping, the capacity that `*.usage` states sum to is `*.limit`; a `storage.*` monitor that reports both uses `storage.size` for the raw installed capacity and `storage.limit` for the usable capacity. Existing mappings that pair `storage.size` with `storage.usage` (the Enterprise EMCUnity, InfiniboxREST, and DellEMCPowerStoreREST file systems) are kept. Memory modules retain the established `hw.memory.limit` name |
| `*.operations` | Count of operations |
| `*.operation_time` | Time spent performing operations |
| `*.io` | Amount of data transferred |

Convert percentages to ratios, preferably in the mapping expression with the required `=` syntax (a `divide` compute by 100 in the source is also valid):

```yaml
metrics:
  hw.gpu.utilization: = percent2Ratio($3)
```

Do not use a raw percentage with unit `1`, and do not write deprecated function syntax without `=`.

## 11. What not to do

- Do not mirror an SNMP OID, MIB object, API field, SQL column, or vendor counter name.
- Do not encode units in metric names.
- Do not create one metric per state when a state set or state attribute models the dimension.
- Do not duplicate direction in a metric name.
- Do not create vendor-prefixed root metrics.
- Do not copy a cataloged legacy name into a new connector without checking these rules and comparable current connectors.
- Do not declare metric metadata locally when an inherited semconv dictionary already provides it.

## 12. Final decision checklist

Before adding or changing a mapping:

1. Is the domain correct, including the `hw`/`system`/`storage` and `system`/`process` boundaries?
2. Does the exact metric or measurement pattern already exist in the catalog or semconv dictionaries?
3. Did you check OpenTelemetry semantics without silently breaking an established MetricsHub encoding?
4. Are variants attributes rather than separate metric names?
5. Do attribute keys match the established metric family?
6. Are unit and instrument type correct and inherited where possible?
7. For status metrics, do translations emit only the declared state set, or `unknown` from a translation?
8. For ratios, are percentages converted, with `= percent2Ratio(...)` in the mapping or a `divide` compute?
9. For cumulative families, is the source a running total, or converted from a rate with `= fakeCounter(...)`?

When uncertain, prefer a generic established metric with precise attributes and request model review before creating a new namespace.

# Rules for Metrics and Attributes Naming

## Purpose

This document defines the **metric naming and modeling rules** that MUST be followed when implementing MetricsHub connectors.

All connectors:

- MUST use **OpenTelemetry semantic conventions** whenever they exist.
- MUST reuse existing MetricsHub metric names before introducing new ones.
- MUST extend conventions in a consistent, structured, and attribute-driven way.
- MUST NOT invent arbitrary metric names directly from SNMP MIBs, REST payloads, or vendor documentation.

This [complete list](METRICS.md) is the authoritative reference of what already exists.

---

# 1. Core Design Principles

## 1.1 Metrics Are Domain-Oriented

Metric names follow a structured namespace:

```
<domain>.<subsystem>.<measurement>
```

Examples:

- `hw.temperature`
- `system.cpu.utilization`
- `db.server.connections`
- `storage.io`
- `http.server.requests`

The **first segment defines the domain**. This is critical.

### Main domains currently used

| Domain        | Scope                                           |
| ------------- | ----------------------------------------------- |
| `hw`          | Physical hardware components                    |
| `system`      | OS-level metrics                                |
| `process`     | Process-level metrics                           |
| `db`          | Database server metrics                         |
| `storage`     | Storage systems and arrays                      |
| `http`        | HTTP services                                   |
| `tcp` / `udp` | Network protocol metrics                        |
| `firewall`    | Firewall appliances                             |
| `ssl`         | SSL/TLS components                              |
| `service`     | Logical services (load balancers, app services) |
| `lb_server`   | Load balancer server metrics                    |
| `gen_ai`      | Generative AI inference servers                 |

Never mix domains.

---

## 1.2 Attributes Over Metric Explosion

If you are about to create:

```
hw.disk.read.bytes
hw.disk.write.bytes
```

Stop.

Correct approach:

```
system.disk.io{disk.io.direction="read"}
system.disk.io{disk.io.direction="write"}
```

Use attributes to represent dimensions:

- Direction (`read`, `write`, `receive`, `transmit`)
- State (`used`, `free`, `idle`)
- Type (`physical_disk`, `gpu`, `controller`)
- Protocol (`tcp`, `udp`, `nfs_v4`)
- Limit type (`high.critical`, `low.degraded`)
- Cache state (`hit`, `miss`)

Metric names represent **what is measured**, not variants.

---

## 1.3 Reuse Before Extending

Before creating a new metric:

1. Search both metric lists.
2. Check OpenTelemetry semantic conventions.
3. Check if an attribute can model your case.

If a metric already exists in Enterprise or Community lists, reuse it.

Examples of reusable patterns:

- `*.limit`
- `*.usage`
- `*.utilization`
- `*.operations`
- `*.operation_time`
- `*.io`
- `*.errors`
- `*.status`
- `*.size`
- `*.connections`
- `*.sessions`

---

# 2. Domain Guidelines

---

# 2.1 `hw` — Hardware Domain

Covers physical components:

- CPU
- GPU
- Memory modules
- Physical disks
- Fans
- Power supplies
- Batteries
- Enclosures
- Network interfaces
- Robotics / tape drives

### Common hardware metrics

| Pattern                 | Meaning               |
| ----------------------- | --------------------- |
| `hw.status`             | Component health      |
| `hw.temperature`        | Temperature value     |
| `hw.temperature.limit`  | Thresholds            |
| `hw.power`              | Power consumption     |
| `hw.power.limit`        | Power thresholds      |
| `hw.errors`             | Hardware errors       |
| `hw.network.io`         | Interface traffic     |
| `hw.logical_disk.usage` | Logical storage usage |

### Correct Modeling Example

Wrong:
```
dellFanCriticalTemperature
```

Correct:
```
hw.temperature{hw.type="fan"}
hw.temperature.limit{limit_type="high.critical", hw.type="fan"}
```

### Vendor-specific hardware

Use vendor attributes only when needed:

```
hw.status{hw.type="controller",netapp.storage.type="node"}
hw.status{hw.type="controller",dell.storage.type="director"}
```

Do NOT encode vendor names in metric names.

---

# 2.2 `system` — Operating System Domain

Covers OS-level metrics:

- CPU
- Memory
- Filesystem
- Disk
- Network
- Paging
- Processes

### CPU

```
system.cpu.time{system.cpu.state="user"}
system.cpu.utilization{system.cpu.state="idle"}
```

Do NOT create:

```
system.cpu.user_time
system.cpu.idle_percent
```

Use state attributes.

---

### Memory

```
system.memory.usage{system.memory.state="used"}
system.memory.utilization{system.memory.state="cached"}
```

---

### Disk

```
system.disk.io{disk.io.direction="read"}
system.disk.operations{disk.io.direction="write"}
```

---

### Filesystem

```
system.filesystem.usage{system.filesystem.state="used"}
system.filesystem.utilization{system.filesystem.state="free"}
```

---

# 2.3 `process` — Process Domain

Used for monitoring specific processes:

```
process.cpu.time
process.memory.usage
process.disk.io{disk.io.direction="read"}
process.thread.count
```

Never mix process metrics into `system`.

---

# 2.4 `db` — Database Domain

Structured as:

```
db.server.*
```

This models the database instance, not the host.

---

## Core Database Patterns

### Connections

```
db.server.connections
db.server.current_connections{db.connection.state="active"}
```

---

### Cache

```
db.server.cache.operations{db.cache.state="hit"}
db.server.cache.usage{db.cache.state="free"}
```

Use attributes to distinguish:

- Engine (`db.mysql.engine="innodb"`)
- Cache type (`db.postgresql.cache.type="shared_buffer"`)
- Vendor implementation details

---

### Queries

```
db.server.queries{db.query.state="slow"}
db.server.queries{db.query.state="failed"}
```

---

### Storage

```
db.server.storage.io{db.io.direction="read"}
db.server.storage.operations{db.io.direction="write"}
```

---

### Vendor-Specific DB Extensions

Acceptable:

```
db.server.mariadb.galera_replication.status
db.server.postgresql.replication.lag
db.server.oracle.tablespace.usage
```

Rules:

- Vendor appears after `db.server.<vendor>`
- Only when functionality is vendor-unique
- Reuse generic attributes whenever possible

Never create:

```
mysql_connections_total
oracle_tablespace_percent
```

---

# 2.5 `storage` — Storage Systems

Used for SAN/NAS/storage arrays.

Key pattern:

```
storage.<measurement>
```

Examples:

```
storage.io{storage.type="volume"}
storage.operations{storage.io.direction="read"}
storage.usage{storage.provisioning.state="used"}
storage.limit
storage.status
```

### NetApp-specific extension

```
storage.io{netapp.storage.type="aggregate"}
```

Vendor attribute, not vendor metric name.

---

# 2.6 `http`, `tcp`, `udp`

These follow OpenTelemetry network conventions.

### HTTP

```
http.server.requests
http.server.errors
http.client.requests
```

Use attributes:

- `http.method.type`
- `protocol.version`
- `network.io.direction`

Never:

```
http_get_requests
```

---

### TCP

```
tcp.server.packets{tcp.method="SYN"}
tcp.server.errors
```

---

### UDP

```
udp.server.io
udp.server.errors
```

---

# 2.7 `firewall`

Firewall-specific domain.

Patterns:

```
firewall.sessions
firewall.connections
firewall.vpn.io
firewall.ssl.io
```

Use:

- `protocol`
- `direction`
- `tunnel.phase`

Vendor example:

```
firewall.palo_alto.vsys.sessions
```

Vendor placed between domain and measurement.

---

# 3. Extending the Model

When extending:

## 3.1 Step 1 — Check OTel

If OpenTelemetry defines it → use it exactly.

## 3.2 Step 2 — Check Existing MetricsHub Patterns

Look in both metric reference files.

## 3.3 Step 3 — Extend Conservatively

Correct extension pattern:

```
<domain>.<component>.<measurement>
```

Avoid deep nesting unless justified.

---

# 4. Modeling Vendor-Specific Metrics

### Rule 1 — Prefer attributes

If vendor-specific detail is just a variant:

```
storage.io{vendor.attribute="value"}
```

### Rule 2 — Use vendor namespace only for structural differences

Example:

```
db.server.mariadb.galera_replication.status
```

### Rule 3 — Never encode vendor in root metric name

Wrong:
```
netapp_volume_read_latency
```

Correct:
```
storage.latency{netapp.storage.type="volume"}
```

---

# 5. What NOT To Do

❌ Do not mirror SNMP OID names
❌ Do not encode units in metric names
❌ Do not create one metric per state
❌ Do not duplicate direction in metric name
❌ Do not create vendor-prefixed root metrics

---

# 6. Attribute Naming Rules

Attributes follow OTel-style dotted notation:

Examples:

- `system.cpu.state`
- `db.cache.state`
- `storage.io.direction`
- `network.transport`
- `limit_type`
- `error.type`
- `hw.error.type`

Use consistent casing and naming.

Use `error.type` for non-hardware domains, and `hw.error.type` for hardware errors such as `hw.errors`.

---

# 7. Limits, Usage, Utilization

Follow strict semantic meaning:

| Metric             | Meaning                          |
| ------------------ | -------------------------------- |
| `*.limit`          | A bound of the corresponding metric: a total capacity (`system.memory.limit`, `system.filesystem.limit`), a link/design speed (`hw.network.bandwidth.limit`), or an alerting threshold whose direction and severity `limit_type` gives (`hw.temperature.limit{limit_type="high.critical"}`, `hw.fan.speed.limit{limit_type="low.degraded"}`) |
| `*.usage`          | Absolute used value              |
| `*.utilization`    | Ratio with unit `1`, typically between 0 and 1 (it exceeds 1 past a soft limit) — always convert percentages, e.g. with `percent2Ratio($n)` |
| `*.size`           | Total size                       |
| `*.operations`     | Count of operations              |
| `*.operation_time` | Time spent performing operations |
| `*.io`             | Volume of data transferred       |

Do not mix these meanings.

---

# 8. Decision Tree for AI Agents

When implementing a connector:

1. Identify the domain.
2. Search existing metric names.
3. Reuse measurement pattern.
4. Use attributes for variants.
5. Only introduce vendor namespace if structurally required.
6. Validate against OTel semantics.

If unsure, default to:
- Generic metric
- Rich attributes
- No vendor prefix

---

# 9. Final Rule

MetricsHub is not a raw metric exporter.

It is a **semantic normalization layer** aligned with OpenTelemetry.

Connectors must normalize vendor metrics into this model.

If you find yourself copying a vendor metric name directly — you are almost certainly doing it wrong.

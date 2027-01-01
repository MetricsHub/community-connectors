keywords: detection, criteria, connector matching, developer guide
description: Detection lifecycle, execution semantics, and criterion selection strategy for MetricsHub connectors.

# Detection Criteria

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

## Detection in the Runtime Lifecycle

Detection is the first phase of monitoring one resource. Connectors have already been compiled and loaded by MetricsHub; detection decides which of them actually apply to the configured resource.

Users usually configure a resource and its protocols, not a connector name. For example:

```yaml
resources:
  myHost:
    attributes:
      host.name: my-host
      host.type: Windows
    protocols:
      wmi:
        username: Administrator
        password: encryptedPassword
```

MetricsHub evaluates the loaded connectors against that resource and keeps only the applicable ones.

## How Connector Selection Works

A connector is considered applicable only if all of the following are true:

- the runtime can execute the connector with the protocols configured on the resource (for example, `commandLine` requires SSH, WMI, WinRM or [local commands](../sources/command-line.html#where-the-command-runs), while `http` requires HTTP)
- `connector.detection.appliesTo` contains the resource `host.type` configured by the user, or one of the types the host may be when the user configures none
- every criterion in `connector.detection.criteria` succeeds
- the connector is not superseded by another applicable connector through `connector.detection.supersedes`

### Criteria Must Identify the Product

`appliesTo` is not a criterion. When the user does not configure `host.type`, MetricsHub guesses the types the host may be from its protocols (a Linux SNMP agent may be a Linux server, a storage system, a network device or a management card) and tests the connectors of all of them. It then keeps the type that the matching connectors agree on.

- The criteria of a connector must recognize its product, not only a protocol: a criterion that every SNMP agent passes, like the interface table, makes a storage system look like a switch. The switch connectors ([GenericSwitchEnclosure](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/GenericSwitchEnclosure/GenericSwitchEnclosure.yaml), [MIB2Switch](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/MIB2Switch/MIB2Switch.yaml)) also require the BRIDGE-MIB, and [MIB2Router](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/MIB2Router/MIB2Router.yaml), for routers and firewalls, which do not implement it, the ENTITY-SENSOR-MIB sensor table and the ENTITY-MIB.
- When connectors of different types match the same host, one supersedes the others, or the host reports its devices twice. The more specific criterion wins: [MIB2Linux](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/MIB2Linux/MIB2Linux.yaml) supersedes `MIB2`, `MIB2Router` supersedes `MIB2` and `MIB2Linux`, and the switch connectors, which require the BRIDGE-MIB, supersede `MIB2Linux` and `MIB2Router`, because a switch that runs Linux also says Linux, and a switch with sensors also passes the criteria of `MIB2Router`.
- A connector that sends credentials first checks, without them, that the host is the expected service. See the `http` criteria of [Redfish](http.html#examples).

## Detection Properties Reference

```yaml
connector:
  detection:
    appliesTo: [ Linux ]
    supersedes: [ GenericConnector ]
    disableAutoDetection: false
    onLastResort: temperature
    tags: [ hardware, linux ]
    criteria:
    - type: ...
```

| Property | Required | Description |
| --- | --- | --- |
| `appliesTo` | Yes | Resource `host.type` values the connector supports (e.g. `Linux`, `Windows`, `Network`, `Storage`, `OOB`). |
| `criteria` | Yes | Ordered list of checks; all must succeed. |
| `supersedes` | No | Connector IDs this connector replaces: when both match, the superseded one is dropped. |
| `disableAutoDetection` | No | `true`: the connector is not tried unless the user names it, in `connectors` or in `additionalConnectors`. A category (`#hardware`) does not name it. Listed without `+` (`connectors: [ YourConnector ]`), it is tested like any other connector: its `appliesTo`, criteria and `supersedes` apply. Use for connectors that depend on user-configured [variables](../reuse-and-configuration.html) or are intrusive. |
| `onLastResort` | No | A monitor type, or a list of monitor types (e.g. `temperature`, `[ network, enclosure ]`). The connector is activated only if no other detected connector already discovers one of these monitor types — the fallback pattern for generic connectors (see [lmsensors](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/lmsensors/lmsensors.yaml) and [MIB2Switch](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/MIB2Switch/MIB2Switch.yaml)). A connector left out this way supersedes nothing: the connectors of its `supersedes` stay. Unless it supersedes other connectors, its criteria are tested after the others, and only when none of them discovers one of these monitor types: a costly or intrusive criterion (see [DiskPart](https://github.com/metricshub/community-connectors/blob/main/src/main/connector/hardware/DiskPart/DiskPart.yaml)) does not run when it is not needed. When the connectors are tested simultaneously, it gets what the others left of the detection timeout (2 minutes), and is not tested at this discovery when they took all of it. |
| `tags` | No | Free-form labels (`hardware`, `linux`, `database`, ...). Users can include/exclude connectors in bulk with `#tag` / `!#tag` in their `connectors:` configuration; the `hardware` tag also drives the engine's hardware-specific post-processing. |

The host type (declared or detected) and the criteria choose the connectors, wherever the host is: the machine MetricsHub runs on or a remote one. One exception: unless the user names it, automatic detection does not test everywhere a connector that has a [criterion with `executeLocally: true`](command-line.html#where-automatic-detection-tests-executelocally).

Individual criteria additionally accept `forceSerialization: true` — see the `forceSerialization` section of [Sources](../sources/index.html) for semantics.

## Execution Semantics

- No detection block, or an empty criteria list: connector does not match.
- At least one criterion failed: connector does not match.
- All criteria succeeded: connector matches.
- Criterion order matters for cost and troubleshooting readability.

## Result Matching Basics

Most criteria support `expectedResult`.
When present, it is evaluated as a case-insensitive Java regular expression, found anywhere in the result: use `^` and `$` to anchor it. In the `commandLine`, `snmpGet`, `snmpGetNext`, `wbem` and `wmi` criteria, `^` and `$` also match at each line. See [Regular Expressions](../references-and-expressions.html#regular-expressions).

When `expectedResult` is not provided, behavior depends on criterion type, but usually means "non-empty result is enough".

## Table Serialization Model

Several criteria (`wmi`, `wbem`, `sql`, `jmx`) evaluate query results as a serialized table:

- Internal table shape: `List<List<String>>`
- Serialization: one row per line, each cell followed by `;`, a `;` inside a cell written `,`

For example, the below table:

| id | state | value |
| --- | --- | --- |
| disk0 | ok | 42 |
| disk1 | failed | 0 |

Will be serialized as the below text form, for evaluating the regular expression in `expectedResult`:

```text
disk0;ok;42;
disk1;failed;0;
```

Sources write a table out as text in a similar form where a text is expected (see [Serialization Details](../sources/index.html#serialization-details-you-must-know)).

> [!TIP]
> Prefer regexes that explicitly account for semicolon separators and line boundaries when matching table-backed criteria.

## Ordering Strategy (Cheap to Expensive)

Recommended order inside `connector.detection.criteria`:

1. `deviceType` / `productRequirements`
2. Very cheap protocol probes (`snmpGetNext`, lightweight `http` status check)
3. Deeper semantic checks (`wmi`, `wbem`, `sql`, `jmx`, heavy `commandLine`)

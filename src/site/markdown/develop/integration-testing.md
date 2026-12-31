keywords: integration testing, replay tests, emulation, connector validation
description: Replay integration testing workflow for MetricsHub connectors using config/emulation/expected resources.

# Integration Testing

<!-- MACRO{toc|fromDepth=2|toDepth=3|id=toc} -->

This page assumes your connector already works when run interactively — the CLI workflow, including `--record` and the emulation options used below, is covered in [Run and Debug Locally](run-and-debug.html).

To create a new integration test, follow these steps:

Reference: [MetricsHub Recording and Emulation Guide](https://github.com/MetricsHub/metricshub-community/blob/main/EMULATION.md)

## 1. Prepare IT Resources Structure

Create the connector-specific resources folder under `src/it/resources/` e.g., `src/it/resources/Linux/`.

Under this folder, create the following subfolders:

| Folder      | Description                                         |
| ----------- | --------------------------------------------------- |
| `config`    | Contains `metricshub.yaml` used for replay          |
| `emulation` | Contains recorded protocol data and emulation files |
| `expected`  | Contains `expected.yaml`, the expected IT output    |

> [!IMPORTANT]
> You must name the connector-specific resources folder exactly as the connector identifier configured in the `metricshub.yaml` (e.g., for `+Linux` in `metricshub.yaml` create `src/it/resources/Linux/`).

## 2. Record and Organize Emulation Data

Use the MetricsHub CLI with the `--record` option to capture protocol exchanges (HTTP requests/responses, SSH commands, WMI queries, etc.):

```bash
metricshub <hostname> -t <type> --ssh-username userName --ssh-password userPassword -c +Linux --record
```

Recorded protocol files are generated in protocol-specific folders under the MetricsHub logs directory:
- Linux: `/opt/metricshub/logs/<protocol>/`
- Windows: `C:\Program Files\MetricsHub\logs\<protocol>\`

Each protocol folder contains an `image.yaml` index file plus response/data files.

Supported protocol folders include: `http`, `snmp`, `ssh`, `wbem`, `jdbc`, `ipmi`, `jmx`, `wmi`

### Special Case for SNMP Connectors

For SNMP connectors, use the `snmpcli` command to record walk files:

```bash
snmpcli dev-01 --walk 1.3.6.1 --community public --version v1 --port 161 --timeout 60 > /opt/metricshub/logs/snmp/1.3.6.1.walk
```

You may generate **multiple `.walk` files** (e.g., for different OIDs or components).

### Organize Emulation Files

Copy the recorded protocol folders (e.g., `http`, `ssh`, `snmp`, etc.) into the connector's `src/it/resources/<MyConnectorId>/emulation` folder, organizing them by protocol:

```
src/it/resources/<MyConnectorId>/emulation/
├── http/
│   ├── image.yaml
│   └── response files...
├── ssh/
│   ├── image.yaml
│   └── response files...
└── snmp/
    ├── 1.3.6.1.walk
    └── other .walk files...
```

## 3. Prepare the `config` Folder

Add a minimal `metricshub.yaml` config under `src/it/resources/<MyConnectorId>/config` (e.g. `src/it/resources/Linux/config`). Example for Linux:

```yaml
otel:
  otel.exporter.otlp.metrics.protocol: noop
patchDirectory: src/main/connector
resources:
  localhost:
    attributes:
      host.name: localhost
      host.type: linux
    protocols:
      emulation:
        ssh:
          directory: src/it/resources/Linux/emulation/ssh
    connectors: [ +Linux ]
```

For protocol-specific emulation directories, configure each protocol under the `emulation` section:
- `http`: for HTTP/HTTPS API calls
- `ssh`: for SSH command execution
- `snmp`: for SNMP queries
- `wbem`: for WBEM/CIM operations
- `jdbc`: for database connections
- `ipmi`: for IPMI commands
- `jmx`: for JMX queries
- `wmi`: for WMI queries

> [!IMPORTANT]
> Make sure to set the `patchDirectory` to the location of your connector source code (e.g., `src/main/connector`) so that the connector code is used during the IT.

## 4. Generate the Expected Output

Create your connector's test class as described in section 5 below, then run it with `-DwriteExpected`:

```bash
mvn verify -DfailIfNoTests=false -DwriteExpected -Dit.test=MyConnectorIT
```

This writes `src/it/resources/<MyConnectorId>/expected/expected.yaml`, then checks the replay against it. The file holds only what the test compares, one line per attribute and per metric:

```yaml
fan/MyConnector_fan_1:
  attributes:
    connector_id: "MyConnector"
    id: "1"
    name: "Fan 1"
  discoveryMetrics:
    hw.fan.speed.limit: 500
  metrics:
    hw.fan.speed: 5000
    hw.status{hw.type="fan"}: "ok"
```

- Each monitor is named `<type>/<id>`. The monitors, the attributes, and the metrics are sorted.
- A text is in quotes, a number is not. Keep the quotes when you edit the file by hand: YAML reads `1.10` as the number 1.1.
- `discoveryMetrics` holds the metrics that the `discovery` job sets, `metrics` all the others.
- `conditionalCollection`, `legacyTextParameters`, and `endpoint` are written only when they are set.
- A number that depends on the time between the discovery and the collect, such as the result of `rate()` or `fakeCounter()`, is not written: the replay runs twice, and the numbers that differ are left out and listed in the output of the test. The counter of a rate that is always 0 stays 0, and is written. If anything else differs between the two runs, the file is not written and the test fails with the list of differences.
- The detection report, the `__id_count` and `agent.host.name` attributes, and the `metricshub.job.duration`, `metricshub.host.response_time`, and `metricshub.host.requests` metrics are never written nor compared.

Review the file to make sure that it holds the correct telemetry: it is written from what the connector does, right or wrong.

When you modify a connector, run the same command again and review the diff of `expected.yaml`: each changed line must be a change that you intended. You can also edit the file by hand.

> [!NOTE]
> The test fails when a monitor is missing or unexpected. On a monitor, it ignores an attribute or a metric that `expected.yaml` does not hold: to check that a metric is absent, add a test method to the class of your connector.

> [!NOTE]
> The replay runs one discovery cycle: the `discovery` jobs once, and the `simple` jobs twice (at discovery, then at collect). The second `simple` run removes the instances that the first run created and the second run no longer returns (see [When Instances Are Removed](monitors-and-jobs.html#when-instances-are-removed)). A recording that answers the two runs with different rows therefore removes instances from the expected output.

## 5. Add the Connector to the IT Tests

Create `src/it/java/org/metricshub/connector/it/MyConnectorIT.java`, replacing `MyConnector` with your connector identifier:

```java
package org.metricshub.connector.it;

class MyConnectorIT extends AbstractConnectorReplayIT {

	MyConnectorIT() {
		super("MyConnector");
	}
}
```

The class inherits the replay test from `AbstractConnectorReplayIT`. Each connector has its own test class to minimize merge conflicts and provide clear JUnit output per connector.

For connectors that have specific service criteria (e.g., Windows-only), add the appropriate condition annotation to the class:

```java
@EnabledOnOs(WINDOWS)
class MyWindowsConnectorIT extends AbstractConnectorReplayIT {

	MyWindowsConnectorIT() {
		super("MyWindowsConnector");
	}
}
```

Run your connector's test alone with:

```bash
mvn verify -DfailIfNoTests=false -Dit.test=MyConnectorIT
```

`mvn verify` without `-Dit.test` also runs `ConnectorLibraryIT` on the whole library, which refuses a mapping value in the [legacy syntax](references-and-expressions.html#legacy-syntax) and names the file, the location and the expression to write. Run it alone with `-Dit.test=ConnectorLibraryIT`.

## 6. Debugging and Troubleshooting

> [!TIP]
> To debug the integration test, you can run your connector's `<ConnectorId>IT` class in debug mode from your IDE. If you want to generate log files during the test execution, set the `loggerLevel` system property to `debug`, and specify a log directory using `outputDirectory`:

```yaml
otel:
  otel.exporter.otlp.metrics.protocol: noop
patchDirectory: src/main/connector
loggerLevel: debug            # Available logger levels: trace, debug, info, warn, error
outputDirectory: src/it/logs  # Directory where logs will be saved
resources:
  localhost:
    attributes:
      host.name: localhost
      host.type: linux
    protocols:
      emulation:
        ssh:
          directory: src/it/resources/Linux/emulation/ssh
    connectors: [ +Linux ]
```

> [!NOTE]
> Depending on the connector behavior and how MetricsHub executes requests in parallel, you may end up with a recording where the same request is executed twice but returns different results — for example, a temperature value changing between the first and second execution. In such cases, the expected output may randomly differ from one execution to another because requests are not executed in the exact same order that they were recorded.
> If this is the case for now, keep only unique requests in the image. We plan to enhance the framework to add an identifier (optional) to the recorded requests in order to be able to distinguish them during the replay and match them with the expected output, even if they are executed in a different order or multiple times.

> [!NOTE]
> Another scenario can also happen due to race conditions: a connector may reference sources that are only available during the second collection cycle. Since MetricsHub runs monitor jobs in parallel, a referenced source might not yet be available during the very first collection. In that case, the integration test may fail even if the expected output was generated successfully at a given execution time T.
> When this happens, the connector design itself should really be reconsidered to avoid such behavior. A source being unavailable for another dependent source is not considered normal, even during the first collection cycle.

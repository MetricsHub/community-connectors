# Connector Development Guide for AI Agents

This repository contains MetricsHub Community connector sources.
Use this guide when creating, reviewing, or fixing connectors. This file, [RULES_FOR_METRICS.md](RULES_FOR_METRICS.md), and [METRICS.md](METRICS.md) are the reference for both the Community and the Enterprise connectors: they override any other connector instruction, such as the files synced by `connector-agent-kit` (`.claude/`, `.codex/`, `.agents/`, `tools/connector-validate/`) or a `metricshub-connector` skill. In enterprise-connectors, the differences listed in its own AGENTS.md (paths, families, IT package, `patchDirectory`, catalog) win over this file.

## Scope and Paths

- Connector Developer Guide: `src/site/markdown/develop/` (start with `index.md`; online: <https://metricshub.org/community-connectors/develop/quick-start.html>). Read the page for a directive before using it.
- Connectors: `src/main/connector/<family>/<ConnectorId>/<ConnectorId>.yaml`, where `<family>` is `hardware`, `system`, or `database`. Embedded files that the connector executes (`.awk`, headers, scripts) stay in the same connector folder.
- `src/main/connector/semconv/` (`Hardware`, `System`, `Storage`, `Database`, `K8s`) contains metric metadata dictionaries. Connectors inherit them (for example, `extends: [ ../../semconv/Hardware ]`) and declare a local `metrics:` entry only when no dictionary defines the metric; see the [Semconv Reuse Strategy](src/site/markdown/develop/mapping-metrics-semconv.md#semconv-reuse-strategy). Enterprise connectors import these dictionaries, so changes affect both editions.
- Integration tests use `src/it/resources/<ConnectorId>/`, which `ConnectorReplayIT` replays; see [Integration Testing](src/site/markdown/develop/integration-testing.md).

## Non-Negotiable Rules

- Test with the lowercase `metricshub` CLI, which ships with every MetricsHub installation; see [Run and Debug Locally](src/site/markdown/develop/run-and-debug.md). If it is not on `PATH`, say so and rely on replay ITs; never report a CLI run that did not happen.
- Never commit transient artifacts like `__pycache__/`, emulator logs, temp files, or captures not meant for source control.
- Commit any emulator or script used to develop or test a connector with the change, next to its integration-test resources (`src/it/resources/<ConnectorId>/`), never under `src/main/connector/` unless the connector itself executes that file.
- Keep commit scope tight: only files required for the connector change.
- A tool added or changed under a connector's `tools:` section follows [Connector Tools](src/site/markdown/develop/tools.md) and passes [What the Review Checks](src/site/markdown/develop/tools.md#what-the-review-checks): treat every parameter as untrusted input, use the narrowest `pattern` or `enum`, never accept code, a URL host, or an unbounded path, escape wider values where inserted, mark anything that changes the host `destructive: true`, and give the tool and every parameter a complete `description`. User documentation is generated from these fields; do not edit `metricshub-doc` by hand. `ConnectorToolsIT`, run by `mvn verify`, validates declarations.
- Mapping expressions (`= ...`) and AWK scripts (AWK sources and computes) follow the [AWK Review Checklist](src/site/markdown/develop/references-and-expressions.md#awk-review-checklist) of the Connector Developer Guide: MetricsHub does not reject every bad expression or script when it loads a connector, so every connector review checks them.
- Line endings: every text file is stored with LF (`.gitattributes`: `* text=auto`) and checked out with the platform's line endings (CRLF on Windows with `core.autocrlf=true`). Write files with the line endings of the checkout, never rewrite a whole file's line endings (`sed -i` and most scripting languages write LF), and check `git diff --stat`: a change as long as the file is a line-ending rewrite. `git ls-files --eol` must never show `i/crlf` or `i/mixed` (`i/none` is a file without line terminator).

## Recommended Connector Structure

- The `connector:` header declares `displayName`, `platforms` and `information` (required), plus `reliesOn` and `version` (recommended); see [Connector Structure](src/site/markdown/develop/connector-structure.md).
- The user documentation of a connector is in `<ConnectorId>.md`, next to `<ConnectorId>.yaml`; `information` in the YAML file is its short description, in one sentence. Write both with a new connector, and update them when a change affects what is monitored, supported or required; see [Connector Documentation](src/site/markdown/develop/documentation.md).
- Prefer one `simple:` job per monitor instead of split `discovery:` and `collect:` jobs when feasible.
- Use explicit, meaningful source names (`login`, `switches`, `ports`, `sensors`) instead of `source(1)`, `source(2)`, etc.
- Put authentication/session setup in root `beforeAll:` and cleanup in `afterAll:`.
- Keep detection cheap and stable, ordered as in [Detection](src/site/markdown/develop/detection/index.md#ordering-strategy-cheap-to-expensive):
  - Start with `deviceType` or `productRequirements`.
  - Then use a cheap protocol probe (`snmpGetNext`, a lightweight HTTP request, or an equivalent fingerprint).
  - Put deeper semantic checks (`wmi`, `wbem`, `sql`, `jmx`, heavy `commandLine`) last.
  - For HTTP/REST, use an unauthenticated endpoint check before an authenticated functional check. Keep the status and body-content checks in separate criteria: a `200` response alone does not identify a product. Use `resultContent: http_status` only for the status criterion and a small endpoint for the body criterion.

## Rules for naming metrics and attributes

Naming metrics and attributes properly is a critical task when designing a connector. All connectors must follow the rules defined in [RULES_FOR_METRICS.md](RULES_FOR_METRICS.md):

- MUST check **OpenTelemetry semantic conventions** and preserve their meaning, while retaining established MetricsHub representations required for compatibility.
- MUST reuse [existing MetricsHub metric names](METRICS.md) before introducing new ones.
- MUST extend conventions in a consistent, structured, and attribute-driven way.
- MUST NOT invent arbitrary metric names directly from SNMP MIBs, REST payloads, or vendor documentation.

MetricsHub is not a raw metric exporter. It is a **semantic normalization layer** aligned with OpenTelemetry.

## Local Validation Loop

1. Compare with similar connectors in the same technology/vendor family.
2. Implement the YAML change.
3. Implement or update an emulator/script when needed.
4. Run `metricshub` against the emulator or device with `-c +<ConnectorId>` to force the connector while developing.
5. Run it again with bare `-c <ConnectorId>`: forcing skips the `appliesTo`, `connectionTypes`, `supersedes`, and `onLastResort` filters, so only the bare run proves that the detection selects the connector where it must. A bare name ignores `disableAutoDetection`: such a connector is tested like the others.
6. Verify:
   - `metricshub.connector.status` is `ok`
   - discovered topology is coherent (no self-parenting, no fake IDs)
   - metric names/labels/units match existing conventions
7. Freeze the behavior in a replay IT as described in [Integration Testing](src/site/markdown/develop/integration-testing.md):
   - `src/it/resources/<ConnectorId>/config/metricshub.yaml`, with `patchDirectory: src/main/connector`
   - `src/it/resources/<ConnectorId>/emulation/<protocol>/`, recorded with `metricshub ... --record` (SNMP uses `.walk` files captured with `snmpcli --walk`)
   - `src/it/resources/<ConnectorId>/expected/expected.yaml`

   `ConnectorReplayIT` replays every folder that has an `expected.yaml`: a connector needs no Java class. Write one, named `<ConnectorId>IT`, only for what `expected.yaml` cannot express.

   Generate `expected.yaml` with `mvn verify -DwriteExpected -Dit.test=ConnectorReplayIT -Dfixture=<ConnectorId>`, for a new connector as well as after a change to an existing one. Review its diff line by line: every changed line must be an intended behavior.
8. Run `mvn verify -Dit.test=ConnectorReplayIT -Dfixture=<ConnectorId>`, then the full `mvn verify` validation that CI runs, including `ConnectorLibraryIT` and `ConnectorToolsIT`.

Name every source after what it holds, never `source(n)`: see Source Names in `src/site/markdown/develop/design-principles.md`. The build rejects a `source(n)` key.

## Connector ITs Against a Working-Tree Engine

The replay ITs (`src/it/java`, run by failsafe) load the engine bundled in the `metricshub-agent` fat jar of the local Maven repository. To check an engine change without installing it, replace the MetricsHub jars on the IT classpath with the `target/classes` folders of the metricshub-community working tree. The fat jar and the extension jars of that version stay last on the classpath, only for the third-party libraries (an extension jar holds the libraries it shades, such as snmp-java or H2): their own MetricsHub classes are hidden by the working tree's. The other third-party libraries (jflat, Jawk...) come from the engine snapshot of the local repository, not from the working tree. Nothing is installed, so other work that uses the local repository keeps its engine.

1. In the metricshub-community working tree, compile: `mvn -o compile` the first time, then only the changed modules (`mvn -o compile -pl metricshub-engine`).
2. In this repository, run only the ITs you need (`-Dit.test`, and `-Dfixture` with the folders to replay), never the whole suite.

PowerShell (quote every `-D`, or PowerShell splits it):

```powershell
$engine = 'C:\path\to\metricshub-community'
$repo = mvn help:evaluate "-Dexpression=settings.localRepository" -q -DforceStdout
$version = mvn help:evaluate "-Dexpression=metricshub-community.version" -q -DforceStdout
$cp = @(Get-ChildItem "$engine\metricshub-*\target\classes" -Directory | ForEach-Object FullName) + "$engine\metricshub-it-common\target\test-classes" + "$repo\org\metricshub\metricshub-agent\$version\metricshub-agent-$version.jar" + @(Get-ChildItem "$repo\org\metricshub\metricshub-*-extension\$version\metricshub-*-extension-$version.jar" | ForEach-Object FullName)
mvn -o verify "-Dmaven.site.skip" "-Dmaven.javadoc.skip" "-Dit.test=ConnectorReplayIT" "-Dfixture=First,Second" "-Dtest=NoSuchTest" "-Dsurefire.failIfNoSpecifiedTests=false" "-Dmaven.test.dependency.excludes=org.metricshub:metricshub-*" "-Dmaven.test.additionalClasspath=$($cp -join ',')"
```

Bash:

```bash
engine=/path/to/metricshub-community
repo=$(mvn help:evaluate -Dexpression=settings.localRepository -q -DforceStdout)
version=$(mvn help:evaluate -Dexpression=metricshub-community.version -q -DforceStdout)
cp="$(ls -d "$engine"/metricshub-*/target/classes | paste -sd,),$engine/metricshub-it-common/target/test-classes,$repo/org/metricshub/metricshub-agent/$version/metricshub-agent-$version.jar,$(ls "$repo"/org/metricshub/metricshub-*-extension/$version/metricshub-*-extension-$version.jar | paste -sd,)"
mvn -o verify -Dmaven.site.skip -Dmaven.javadoc.skip -Dit.test=ConnectorReplayIT -Dfixture=First,Second -Dtest=NoSuchTest -Dsurefire.failIfNoSpecifiedTests=false "-Dmaven.test.dependency.excludes=org.metricshub:metricshub-*" "-Dmaven.test.additionalClasspath=$cp"
```

- The fat jar, the extension jars and the libraries of the engine snapshot must be in the local repository, and as recent as the working tree: run `mvn -U dependency:resolve` (without `-o`) in this repository the first time, and again after updating the engine working tree from `main`. With an older snapshot, the working-tree engine runs with the libraries it had: a `NoSuchMethodError` or `NoClassDefFoundError` in the engine log, and monitors missing from the replays (on 2026-12-10, jflat 1.2.00 instead of 1.3.01: every `json2Table` failed).
- `maven.site.skip` and `maven.javadoc.skip` skip the documentation jars, built before the ITs (about 3 minutes).
- Install the engine instead (`mvn install -DskipTests -pl metricshub-agent,metricshub-emulation-extension,metricshub-it-common,metricshub-internaldb-extension -am`) when the change adds or upgrades a third-party dependency, or deletes a class: the fat jar would still provide the old class.

## MetricsHub CLI Patterns

Use `-pd src/main/connector` so the working tree overrides bundled connectors. A bare `-c <ConnectorId>` tests automatic selection. `-c +<ConnectorId>` forces selection: the criteria still run, but automatic filters such as `appliesTo`, `connectionTypes`, `supersedes`, and `onLastResort` are skipped. Use `-vvv` while debugging. See [Run and Debug Locally](src/site/markdown/develop/run-and-debug.md).

Template:

```bash
metricshub <host> --type <host_type> <protocol_flags> -u <user> -p <password> -pd src/main/connector -c <ConnectorId> -vvv
metricshub <host> --type <host_type> <protocol_flags> -u <user> -p <password> -pd src/main/connector -c +<ConnectorId> -vvv
```

Example against a plain-HTTP REST emulator:

```bash
metricshub localhost --type storage --http --http-port 8080 -u guest -p guest -pd src/main/connector -c MyConnector -vvv
metricshub localhost --type storage --http --http-port 8080 -u guest -p guest -pd src/main/connector -c +MyConnector -vvv
```

## Record and Replay (preferred)

- Record once against a real device: `metricshub <host> -t <type> <protocol flags> -pd src/main/connector -c +<ConnectorId> --record`. For SNMP, capture with `snmpcli <host> --walk <oid> ... > <oid>.walk`.
- Replay without the device: `metricshub localhost -t <type> --emulate-<protocol> src/it/resources/<ConnectorId>/emulation/<protocol> -pd src/main/connector -c +<ConnectorId> -vvv`, for example `--emulate-snmp src/it/resources/MIB2/emulation/snmp`. Replay supplies the protocol, so do not also pass the live protocol flag.
- Supported replay options include `--emulate-http`, `--emulate-snmp`, `--emulate-ssh`, `--emulate-wbem`, `--emulate-jdbc`, `--emulate-ipmi`, `--emulate-jmx`, and `--emulate-wmi`.
- These recordings become the replay IT fixtures; see [Integration Testing](src/site/markdown/develop/integration-testing.md).

Use a live emulator only when no recording exists.

## Emulation for HTTP/REST Connector Testing

- Run an emulator in a separate terminal during development.
- Prefer FastAPI/uvicorn for quick emulation.
- Ensure uvicorn target module is importable:
  - Python module names cannot contain hyphens.
  - If the implementation filename contains hyphens, add an importable wrapper (for example `my_emulator.py`) that exposes `app`.

Example emulator run:

```bash
uvicorn my_emulator:app --host 127.0.0.1 --port 8080
```

## Emulation for SNMP Connector Testing (snmpsim)

Use `snmpsim` only with recordings in a format it supports. It reads `.snmprec` files (or Net-SNMP `.snmpwalk` files), not the MetricsHub `.walk` fixtures under `src/it/resources/`; the community string selects the data file (`--community public` reads `public.snmprec`). MetricsHub consumes its own `.walk` fixtures with `--emulate-snmp`.

Start simulator (common command from snmpsim docs):

```bash
snmpsim-command-responder --data-dir=./snmp-data --agent-udpv4-endpoint=127.0.0.1:1161
```

If your installation exposes legacy entrypoints, an alternative may be:

```bash
snmpsimd.py --data-dir=./snmp-data --agent-udpv4-endpoint=127.0.0.1:1161
```

Then test with MetricsHub (SNMP v2 example):

```bash
metricshub localhost --type network --snmp=2 --community public --snmp-port 1161 -pd src/main/connector -c +<ConnectorId> -vvv
```

Reference: <https://github.com/lextudio/snmpsim> (`pip install snmpsim`). `snmpsimd.py` is the entry point of the old 0.4.x releases; prefer upgrading to `snmpsim-command-responder`.

## Emulation for SSH / Command-Line Connector Testing

For command-based connectors, emulate command outputs with local shell scripts.
Keep scripts deterministic and return realistic stdout/stderr and exit codes.

To test locally without a real SSH remote, use:

```bash
metricshub localhost -t linux --localcommand -pd src/main/connector -c +<ConnectorId> -vvv
```

Because the host is `localhost`, MetricsHub runs `commandLine` sources locally as the current user, with no connection and no credentials (`--ssh -u useless -p useless` still does the same). The commands use the development machine's shell, so test a Linux/UNIX connector this way only on a matching OS. Otherwise, replay recorded outputs with `--emulate-ssh <dir>`; see [Run and Debug Locally](src/site/markdown/develop/run-and-debug.md).

A connector with `executeLocally: true` runs its commands on the machine running MetricsHub, against another host. Its `<ConnectorId>.md` must tell the user to configure `localCommand`, with the username and password that the commands send to the device: `ssh` alone still works in MetricsHub 4.0.00, with a warning, and will not in 5.0.00. Test it with:

```bash
metricshub <host> -t <type> --localcommand --localcommand-username <user> -pd src/main/connector -c +<ConnectorId> -vvv
```

See [Where the Command Runs](src/site/markdown/develop/sources/command-line.md#where-the-command-runs).

## Regression Checklist Before Commit

Follow the complete [Review Checklist](src/site/markdown/develop/contributing.md#review-checklist). In particular:

- Detection is deterministic, follows the documented cheap-first order, and passes without `+` forcing.
- Translation tables resolve, and `hw.status` produces only its declared state set: `ok`, `degraded`, or `failed` (a translation (typically its `default:`) may give `UNKNOWN` for a vendor value that reports no health, which reports no state; never `critical`); map vendor critical/non-recoverable states to `failed`. `state="present"` and `state="predicted_failure"` are separate boolean (`0`/`1`) series, not translated health values, and a new mapping does not map `state="present"` because MetricsHub supplies it.
- `hw.type` appears on generic metrics shared by component types (`hw.status`, `hw.errors`, `hw.energy`, `hw.power`, `hw.power.limit`, `hw.power_state`), and a new mapping never puts it on type-specific metrics such as `hw.temperature`, `hw.fan.speed`, or `hw.voltage` (the existing Enterprise `hw.gpu.clock{hw.type=...}` signatures are kept; see [RULES_FOR_METRICS.md](RULES_FOR_METRICS.md) section 4).
- Vendor string and metric naming align with existing or superseded connectors unless a deliberate migration is documented.
- Units and instrument types match inherited semconv metadata; ratios use unit `1`.
- Topology is coherent: stable real IDs (never display names or another changing value), no self-parenting, and actual serial numbers rather than WWNs.
- Mapping keys are stable across collection cycles and do not depend on row order, a transient index, or a changing status/value.
- Monitors come from an inventory: do not filter rows that create instances by state or value, and preserve the entity row when a fan-out request fails (for example, with `joinType: left`); see [Build Instances from an Inventory](src/site/markdown/develop/design-principles.md#9-build-instances-from-an-inventory).
- Reuse a source result across mappings and monitors when possible; do not make redundant remote requests for data already returned by the same endpoint or command.
- Temperature limits use `hw.temperature.limit` with directional severity such as `high.degraded`, `high.critical`, `low.degraded`, or `low.critical`.
- Mapping expressions and AWK scripts pass the AWK Review Checklist.
- Connector tools pass the review in `tools.md` and `ConnectorToolsIT`.
- The targeted replay and full `mvn verify` pass.

## Commit and PR Hygiene

- Commit connector YAML, its IT resources (and test class, if any), and any emulator/script together.
- Keep commit messages explicit about behavior changes (detection, auth, units, labels, topology).
- In PR description, include:
  - what changed
  - why
  - exact `metricshub` test commands used
  - exact targeted and full Maven verification commands, with their results
  - key validation results

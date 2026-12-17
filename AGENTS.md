# Connector Development Guide for AI Agents

This repository contains MetricsHub Community connector sources.
Use this guide when creating, reviewing, or fixing connectors.

## Scope and Paths

- Connector YAML files are under `src/main/connector/`.
- Hardware connectors are usually under `src/main/connector/hardware/<ConnectorId>/`.
- Semantic convention files are under `src/main/connector/semconv/`.

## Non-Negotiable Rules

- `metricshub` (lowercase) is available on the command line. Use it directly.
- Never commit transient artifacts like `__pycache__/`, emulator logs, temp files, or captures not meant for source control.
- Any emulator/script used to develop or test a connector must be committed with the connector YAML.
- Keep commit scope tight: only files required for the connector change.
- A tool added, renamed or changed under a connector's `tools:` section is documented in the user documentation (`MetricsHub/metricshub-doc`, `docs/integrations/ai-agent-integration.md`, section "Connector tools"): its advertised name `<connectorId>_<toolName>`, each parameter (type, required or default value) and a one-line description; a tool declared `destructive: true` is marked as such there.
- Mapping expressions (`= ...`) and AWK scripts (awk sources and computes) follow the [AWK Review Checklist](https://metricshub.org/community-connectors/develop/references-and-expressions.html#awk-review-checklist) of the Community Connectors develop docs: MetricsHub does not check them when it loads a connector, so the review of every connector change does.
- Line endings: every text file is stored with LF (`.gitattributes`: `* text=auto`) and checked out with the platform's line endings (CRLF on Windows with `core.autocrlf=true`). Write files with the line endings of the checkout, never rewrite a whole file's line endings (`sed -i` and most scripting languages write LF), and check `git diff --stat`: a change as long as the file is a line-ending rewrite. `git ls-files --eol` must never show `i/crlf` or `i/mixed` (`i/none` is a file without line terminator).

## Recommended Connector Structure

- Prefer one `simple:` job per monitor instead of split `discovery:` and `collect:` jobs when feasible.
- Use explicit, meaningful source names (`login`, `switches`, `ports`, `sensors`) instead of `source(1)`, `source(2)`, etc.
- Put authentication/session setup in root `beforeAll:` and cleanup in `afterAll:`.
- Keep detection cheap and stable:
  - First criterion: non-auth endpoint/fingerprint.
  - Second criterion: authenticated API check.
  - Prefer `resultContent: http_status` when body checks would produce huge status output.

## Rules for naming metrics and attributes

Naming metrics and attributes properly is a critical task when designing a connector. All connectors must follow the rules defined in [RULES_FOR_METRICS.md](RULES_FOR_METRICS.md):

- MUST use **OpenTelemetry semantic conventions** whenever they exist.
- MUST reuse [existing MetricsHub metric names](METRICS.md) before introducing new ones.
- MUST extend conventions in a consistent, structured, and attribute-driven way.
- MUST NOT invent arbitrary metric names directly from SNMP MIBs, REST payloads, or vendor documentation.

MetricsHub is not a raw metric exporter. It is a **semantic normalization layer** aligned with OpenTelemetry.

## Local Validation Loop

1. Compare with similar connectors in the same technology/vendor family.
2. Implement YAML changes
3. Implement or update an emulator/script.
4. Run `metricshub` against emulator with forced connector selection.
5. Verify:
   - `metricshub.connector.status` is `ok`
   - discovered topology is coherent (no self-parenting, no fake IDs)
   - metric names/labels/units match existing conventions
6. Run Maven build if needed:
   - `mvn clean package`

## Connector ITs Against a Working-Tree Engine

The replay ITs (`src/it/java`, run by failsafe) load the engine bundled in the `metricshub-agent` fat jar of the local Maven repository. To check an engine change without installing it, replace the MetricsHub jars on the IT classpath with the `target/classes` folders of the metricshub-community working tree. The fat jar and the extension jars of that version stay last on the classpath, only for the third-party libraries (an extension jar holds the libraries it shades, such as snmp-java or H2): their own MetricsHub classes are hidden by the working tree's. The other third-party libraries (jflat, Jawk...) come from the engine snapshot of the local repository, not from the working tree. Nothing is installed, so other work that uses the local repository keeps its engine.

1. In the metricshub-community working tree, compile: `mvn -o compile` the first time, then only the changed modules (`mvn -o compile -pl metricshub-engine`).
2. In this repository, run only the ITs you need (`-Dit.test`), never the whole suite.

PowerShell (quote every `-D`, or PowerShell splits it):

```powershell
$engine = 'C:\path\to\metricshub-community'
$repo = mvn help:evaluate "-Dexpression=settings.localRepository" -q -DforceStdout
$version = mvn help:evaluate "-Dexpression=metricshub-community.version" -q -DforceStdout
$cp = @(Get-ChildItem "$engine\metricshub-*\target\classes" -Directory | ForEach-Object FullName) + "$engine\metricshub-it-common\target\test-classes" + "$repo\org\metricshub\metricshub-agent\$version\metricshub-agent-$version.jar" + @(Get-ChildItem "$repo\org\metricshub\metricshub-*-extension\$version\metricshub-*-extension-$version.jar" | ForEach-Object FullName)
mvn -o verify "-Dmaven.site.skip" "-Dmaven.javadoc.skip" "-Dit.test=FirstIT,SecondIT" "-Dtest=NoSuchTest" "-Dsurefire.failIfNoSpecifiedTests=false" "-Dmaven.test.dependency.excludes=org.metricshub:metricshub-*" "-Dmaven.test.additionalClasspath=$($cp -join ',')"
```

Bash:

```bash
engine=/path/to/metricshub-community
repo=$(mvn help:evaluate -Dexpression=settings.localRepository -q -DforceStdout)
version=$(mvn help:evaluate -Dexpression=metricshub-community.version -q -DforceStdout)
cp="$(ls -d "$engine"/metricshub-*/target/classes | paste -sd,),$engine/metricshub-it-common/target/test-classes,$repo/org/metricshub/metricshub-agent/$version/metricshub-agent-$version.jar,$(ls "$repo"/org/metricshub/metricshub-*-extension/$version/metricshub-*-extension-$version.jar | paste -sd,)"
mvn -o verify -Dmaven.site.skip -Dmaven.javadoc.skip -Dit.test=FirstIT,SecondIT -Dtest=NoSuchTest -Dsurefire.failIfNoSpecifiedTests=false "-Dmaven.test.dependency.excludes=org.metricshub:metricshub-*" "-Dmaven.test.additionalClasspath=$cp"
```

- The fat jar, the extension jars and the libraries of the engine snapshot must be in the local repository, and as recent as the working tree: run `mvn -U dependency:resolve` (without `-o`) in this repository the first time, and again after updating the engine working tree from `main`. With an older snapshot, the working-tree engine runs with the libraries it had: a `NoSuchMethodError` or `NoClassDefFoundError` in the engine log, and monitors missing from the replays (on 2026-12-10, jflat 1.2.00 instead of 1.3.01: every `json2Table` failed).
- `maven.site.skip` and `maven.javadoc.skip` skip the documentation jars, built before the ITs (about 3 minutes).
- Install the engine instead (`mvn install -DskipTests -pl metricshub-agent,metricshub-emulation-extension,metricshub-it-common,metricshub-internaldb-extension -am`) when the change adds or upgrades a third-party dependency, or deletes a class: the fat jar would still provide the old class.

## MetricsHub CLI Patterns

Use `-pd` to patch from local connector folder and `-c +<ConnectorId>` to force the connector.

Template:

```bash
metricshub <host> --type <host_type> <protocol_flags> -u <user> -p <password> -pd <connector_dir> -c +<ConnectorId>
```

Example (HTTPS REST connector):

```bash
metricshub localhost --type storage --https --http-port 8080 -u guest -p guest -pd src/main/connector/hardware/BrocadeSANnavREST -c +BrocadeSANnavREST
```

Use `-v` (or repeat `-v`) for deeper troubleshooting.

## Emulation for HTTP/REST Connector Testing

- Run an emulator in a separate terminal during development.
- Prefer FastAPI/uvicorn for quick emulation.
- Ensure uvicorn target module is importable:
  - Python module names cannot contain hyphens.
  - If implementation filename contains hyphens, add an importable wrapper (for example `sannav_emulator.py`) that exposes `app`.

Example emulator run:

```bash
uvicorn sannav_emulator:app --host 0.0.0.0 --port 8080
```

## Emulation for SNMP Connector Testing (snmpsim)

Use `snmpsim` to simulate SNMP agents from recording files either provided by the user in the development task, or that you have created from resources available on the Internet, or from a MIB file.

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
metricshub localhost --type network --snmp=2 --community public --snmp-port 1161 -pd <connector_dir> -c +<ConnectorId>
```

Reference: https://github.com/etingof/snmpsim

## Emulation for SSH / Command-Line Connector Testing

For command-based connectors, emulate command outputs with local shell scripts.
Keep scripts deterministic and return realistic stdout/stderr and exit codes.

To test locally without a real SSH remote, use:

```bash
metricshub localhost -t linux --ssh -u useless -p useless -pd <connector_dir> -c +<ConnectorId>
```

With this option set, MetricsHub executes commands locally as the current user.

## Regression Checklist Before Commit

- Translation tables are declared under `translations:` and references resolve.
- `hw.status` values map to supported statuses (`ok`, `degraded`, `critical`, `failed`, `unknown`).
- Do not add extra `hw.type` labels to non-status metrics unless already established by existing connectors.
- Units are correct and consistent with existing connectors (for example bandwidth in bytes/second when expected).
- `serial_number` contains an actual serial number, not a WWN or unrelated ID.
- Parent/child topology is valid (no self-referential `hw.parent.id`).
- Vendor string and metric naming align with existing/superseded connectors unless a deliberate migration is documented.
- Temperature monitors expose limits when applicable (`hw.temperature.limit` with `limit_type` values that combine direction and severity, such as `high.degraded`, `high.critical`, `low.degraded`, or `low.critical`).
- Connector tools (`tools:` section) are documented in the user documentation's AI Agent Integration page.

## Commit and PR Hygiene

- Commit connector YAML and emulator/script changes together.
- Keep commit messages explicit about behavior changes (detection, auth, units, labels, topology).
- In PR description, include:
  - what changed
  - why
  - exact `metricshub` test commands used
  - key validation results

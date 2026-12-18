# Instructions for AI Agents

Connector development is documented under `src/site/markdown/develop/` (start with `index.md`). Integration tests: `src/site/markdown/develop/integration-testing.md`.

Name every source after what it holds, never `source(n)`: see Source Names in `src/site/markdown/develop/design-principles.md`. The build rejects a `source(n)` key.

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

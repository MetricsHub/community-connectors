package org.metricshub.connector.it;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;

import com.fasterxml.jackson.databind.JsonNode;
import io.jawk.Awk;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.TreeMap;
import java.util.TreeSet;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Stream;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.metricshub.engine.awk.AwkExecutor;
import org.metricshub.engine.awk.MappingExpression;
import org.metricshub.engine.awk.MetricsHubExtensionForJawk;
import org.metricshub.engine.common.helpers.JsonHelper;
import org.metricshub.engine.common.helpers.MetricsHubConstants;
import org.metricshub.engine.connector.deserializer.ConnectorDeserializer;
import org.metricshub.engine.connector.model.Connector;
import org.metricshub.engine.connector.model.ConnectorStore;
import org.metricshub.engine.connector.model.IntermediateConnector;
import org.metricshub.engine.connector.model.RawConnector;
import org.metricshub.engine.connector.model.RawConnectorStore;
import org.metricshub.engine.connector.model.monitor.task.source.JawkSource;
import org.metricshub.engine.connector.model.monitor.task.source.compute.Compute;
import org.metricshub.engine.connector.parser.ConnectorParser;
import org.metricshub.engine.connector.parser.ConnectorStoreComposer;
import org.metricshub.engine.connector.parser.RawConnectorLibraryParser;
import org.metricshub.engine.connector.update.ContentTypeCheck;
import org.metricshub.engine.strategy.utils.EmbeddedFileHelper;

/**
 * Every connector of the library loads and every AWK script compiles, with the engine this repository builds
 * against. The engine leaves out, with a logged error, a connector it refuses, and compiles a script the first
 * time it runs: nothing else tells for a connector without a replay IT.
 */
class ConnectorLibraryIT {

	private static final Path CONNECTOR_DIRECTORY = Path.of("src", "main", "connector");

	/** The catalog of the metric signatures, see RULES_FOR_METRICS.md */
	private static final Path CATALOG = Path.of("METRICS.md");

	/** The information of a connector: its short description, on one line */
	private static final Pattern INFORMATION = Pattern.compile(".{90,170}");

	/** A heading that the page of the connector already has */
	private static final Pattern GENERATED_HEADING = Pattern.compile(
		"^#+ (Target|Prerequisites|Examples|Connector Activation Criteria|Metrics|Tools)\\s*$",
		Pattern.MULTILINE
	);

	/** A link to the documentation of another connector: [Linux System](../../system/Linux/Linux.md) */
	private static final Pattern CONNECTOR_LINK = Pattern.compile("\\]\\(([^):]+)\\.md\\)");

	private static final Pattern CATALOG_ENTRY = Pattern.compile("^- `([^`]+)`");

	private static final Pattern ATTRIBUTE = Pattern.compile("([\\w.-]+)\\s*=\\s*\"([^\"]*)\"");

	private static RawConnectorStore rawConnectorStore;

	private static ConnectorStoreComposer composer;

	private static ConnectorStore connectorStore;

	@BeforeAll
	static void loadConnectors() {
		rawConnectorStore = new RawConnectorStore(CONNECTOR_DIRECTORY);
		composer = ConnectorStoreComposer.builder()
			.withRawConnectorStore(rawConnectorStore)
			.withUpdateChain(ConnectorParser.createUpdateChain())
			.withDeserializer(new ConnectorDeserializer(JsonHelper.buildYamlMapper()))
			.build();
		connectorStore = composer.generateStaticConnectorStore();
		// The connectors declaring variables, with their default values
		connectorStore.addMany(composer.resolveConnectorStoreVariables(connectorStore).getCustomConnectorsMap());
	}

	@Test
	void everySignatureIsCataloged() throws IOException {
		// What the connectors map or collect conditionally, and what they and the semconv dictionaries declare
		final Set<String> used = usedSignatures(CONNECTOR_DIRECTORY);
		final Set<String> cataloged = new TreeSet<>();
		// The legacy and the restricted entries may have no connector left that uses them
		final Set<String> mayBeUnused = new TreeSet<>();
		String section = "";
		for (final String line : Files.readAllLines(CATALOG)) {
			if (line.startsWith("## ") || line.startsWith("### ")) {
				section = line;
			}
			final Matcher entry = CATALOG_ENTRY.matcher(line);
			if (entry.find()) {
				final String signature = signature(entry.group(1));
				cataloged.add(signature);
				if (section.contains("Legacy") || section.contains("restricted")) {
					mayBeUnused.add(signature);
				}
			}
		}
		assertEquals(
			List.of(),
			used.stream().filter(signature -> !cataloged.contains(signature)).toList(),
			"These signatures are missing from METRICS.md: add them in the same change"
		);
		assertEquals(
			List.of(),
			cataloged.stream().filter(signature -> !used.contains(signature) && !mayBeUnused.contains(signature)).toList(),
			"No connector or semconv dictionary uses these METRICS.md entries: remove them, or move them to Legacy"
		);
	}

	/**
	 * The signatures of the YAML files under a directory: the keys of every mapping's metrics and
	 * conditionalCollection, and of every metrics declaration, normalized. Engine-internal keys (__) are left out.
	 */
	static Set<String> usedSignatures(final Path directory) throws IOException {
		final Set<String> used = new TreeSet<>();
		try (Stream<Path> files = Files.walk(directory)) {
			for (final Path file : files.filter(file -> file.toString().toLowerCase().endsWith(".yaml")).sorted().toList()) {
				final JsonNode root = RawConnectorLibraryParser.OBJECT_MAPPER.readTree(file.toFile());
				root.path("metrics").properties().forEach(metric -> used.add(signature(metric.getKey())));
				root
					.path("monitors")
					.properties()
					.forEach(monitor ->
						monitor
							.getValue()
							.properties()
							.forEach(job ->
								Stream.of("metrics", "conditionalCollection")
									.forEach(section ->
										job
											.getValue()
											.path("mapping")
											.path(section)
											.properties()
											.forEach(metric -> used.add(signature(metric.getKey())))
									)
							)
					);
			}
		}
		used.removeIf(signature -> signature.startsWith("__"));
		return used;
	}

	/** A metric key as the catalog writes it: the name, then its attributes sorted by key, with no spaces. */
	static String signature(final String key) {
		final int brace = key.indexOf('{');
		if (brace < 0) {
			return key.strip();
		}
		final Set<String> attributes = new TreeSet<>();
		final Matcher attribute = ATTRIBUTE.matcher(key.substring(brace));
		while (attribute.find()) {
			attributes.add(attribute.group(1) + "=\"" + attribute.group(2) + "\"");
		}
		return key.substring(0, brace).strip() + "{" + String.join(",", attributes) + "}";
	}

	@Test
	void everyConnectorFileLoads() throws IOException {
		final List<String> unloaded = new ArrayList<>();
		// The store is keyed by file name, case-insensitive: of two files with the same name, only one loads
		final Map<String, Path> ids = new TreeMap<>(String.CASE_INSENSITIVE_ORDER);
		try (Stream<Path> files = Files.walk(CONNECTOR_DIRECTORY)) {
			for (final Path file : files.sorted().toList()) {
				final String name = file.getFileName().toString();
				if (name.toLowerCase().endsWith(".yaml") && isConnector(file)) {
					final String id = name.substring(0, name.length() - ".yaml".length());
					final Path other = ids.putIfAbsent(id, file);
					if (other != null) {
						unloaded.add(file + ": its id is also that of " + other);
					} else if (!connectorStore.getStore().containsKey(id)) {
						unloaded.add(file + ": " + loadError(id, file));
					}
				}
			}
		}
		assertEquals(List.of(), unloaded, "These connector files did not load");
	}

	/** The engine only logs that a connector does not load: the file is parsed again for the reason. */
	private static String loadError(final String id, final Path file) {
		IntermediateConnector connector = null;
		try {
			connector =
				new IntermediateConnector(
					id,
					ConnectorParser.withNodeProcessorAndUpdateChain(file.getParent()).parseRaw(file.toFile())
				);
			composer.parseConnector(connector);
			return "it parses alone, see the other files";
		} catch (Exception e) {
			// This parse does not substitute the variables: an error may then come from a placeholder
			final String caveat = connector != null && connector.hasVariables()
				? " (variables not substituted here, the engine log at debug level has the reason)"
				: "";
			return e.getClass().getSimpleName() + ": " + e.getMessage() + caveat;
		}
	}

	/** A connector declares <code>connector.displayName</code>. A YAML file that does not parse counts as one. */
	private static boolean isConnector(final Path file) {
		try {
			return RawConnectorLibraryParser.OBJECT_MAPPER.readTree(file.toFile()).path("connector").hasNonNull("displayName");
		} catch (IOException e) {
			return true;
		}
	}

	@Test
	void authenticationCheckIsOnOneCriterion() throws IOException {
		// The connectors as the engine merges them: a criterion inherited through extends counts. The deserialized
		// connector cannot tell, as the engine ignores the flag where it gives no verdict.
		final List<String> misplaced = new ArrayList<>();
		for (final Map.Entry<String, RawConnector> raw : rawConnectorStore.getStore().entrySet()) {
			final JsonNode connector = RawConnectorLibraryParser.OBJECT_MAPPER.readTree(raw.getValue().getByteConnector())
				.path("connector");
			final Map<String, JsonNode> lists = Map.of(
				"detection.criteria",
				connector.path("detection").path("criteria"),
				"healthChecks",
				connector.path("healthChecks")
			);
			for (final Map.Entry<String, JsonNode> list : new TreeMap<>(lists).entrySet()) {
				int flagged = 0;
				for (final JsonNode criterion : list.getValue()) {
					if (criterion.path("authenticationCheck").asBoolean()) {
						flagged++;
						final String type = criterion.path("type").asText();
						// A remote command gives no verdict: the protocol check of SSH, WMI or WinRM gives it
						final boolean localCommand =
							"commandLine".equalsIgnoreCase(type) && criterion.path("executeLocally").asBoolean();
						if (!"http".equalsIgnoreCase(type) && !localCommand) {
							misplaced.add(
								"%s %s: authenticationCheck on a %s criterion%s".formatted(
									raw.getKey(),
									list.getKey(),
									type,
									"commandLine".equalsIgnoreCase(type) ? " without executeLocally" : ""
								)
							);
						}
					}
				}
				if (flagged > 1) {
					misplaced.add("%s %s: %d criteria flagged authenticationCheck".formatted(raw.getKey(), list.getKey(), flagged));
				}
			}
		}
		assertEquals(
			List.of(),
			misplaced,
			"authenticationCheck goes on one criterion at most, http or commandLine with executeLocally, in detection.criteria and in healthChecks"
		);
	}

	@Test
	void everyTableJoinWritesItsJoinType() throws IOException {
		// The engine fills in the default join type: only the YAML as written tells whether the connector chose one
		final List<String> withoutJoinType = new ArrayList<>();
		try (Stream<Path> files = Files.walk(CONNECTOR_DIRECTORY)) {
			for (final Path file : files.filter(file -> file.toString().toLowerCase().endsWith(".yaml")).sorted().toList()) {
				tableJoinsWithoutJoinType(
					RawConnectorLibraryParser.OBJECT_MAPPER.readTree(file.toFile()),
					file.toString(),
					withoutJoinType
				);
			}
		}
		assertEquals(List.of(), withoutJoinType, "These tableJoin sources write neither joinType: inner nor joinType: left");
	}

	/** Adds to <code>found</code> the path of each tableJoin source of the node that does not write its joinType. */
	private static void tableJoinsWithoutJoinType(final JsonNode node, final String where, final List<String> found) {
		// joinType: with no value is null, and the engine reads null as inner
		if ("tableJoin".equalsIgnoreCase(node.path("type").asText()) && !node.path("joinType").isTextual()) {
			found.add(where);
		}
		if (node.isArray()) {
			node.forEach(item -> tableJoinsWithoutJoinType(item, where, found));
		} else {
			node.properties().forEach(entry -> tableJoinsWithoutJoinType(entry.getValue(), where + "." + entry.getKey(), found));
		}
	}

	@Test
	void everyMappingValueIsATextOrAnExpression() throws IOException {
		// The legacy syntax ($1, ${awk::...}, rate($3)...) is deprecated: write an = expression
		final List<String> legacy = new ArrayList<>();
		try (Stream<Path> files = Files.walk(CONNECTOR_DIRECTORY)) {
			for (final Path file : files.filter(file -> file.toString().toLowerCase().endsWith(".yaml")).sorted().toList()) {
				RawConnectorLibraryParser.OBJECT_MAPPER.readTree(file.toFile())
					.path("monitors")
					.properties()
					.forEach(monitor ->
						monitor
							.getValue()
							.properties()
							.forEach(job ->
								job
									.getValue()
									.path("mapping")
									.properties()
									.forEach(section ->
										section
											.getValue()
											.properties()
											.stream()
											.filter(value -> value.getValue().isTextual())
											.forEach(value -> {
												final String text = value.getValue().asText();
												final String expression = MappingExpression.fromLegacy(text);
												if (!text.equals(expression)) {
													legacy.add(
														"%s monitors.%s.%s.mapping.%s.%s: %s".formatted(
															file,
															monitor.getKey(),
															job.getKey(),
															section.getKey(),
															value.getKey(),
															expression == null ? "rewrite it by hand" : "write " + expression
														)
													);
												}
											})
									)
							)
					);
			}
		}
		assertEquals(List.of(), legacy, "These mapping values use the legacy syntax");
	}

	@Test
	void everyMappingTableIsForEachRowOf() throws IOException {
		// source and type are the legacy spelling of a mapping: forEachRowOf names its table, a simple mapping has none
		final List<String> legacy = new ArrayList<>();
		try (Stream<Path> files = Files.walk(CONNECTOR_DIRECTORY)) {
			for (final Path file : files.filter(file -> file.toString().toLowerCase().endsWith(".yaml")).sorted().toList()) {
				RawConnectorLibraryParser.OBJECT_MAPPER.readTree(file.toFile())
					.path("monitors")
					.properties()
					.forEach(monitor ->
						monitor
							.getValue()
							.properties()
							.forEach(job ->
								Stream.of("source", "type")
									.filter(job.getValue().path("mapping")::has)
									.forEach(key ->
										legacy.add("%s monitors.%s.%s.mapping.%s".formatted(file, monitor.getKey(), job.getKey(), key))
									)
							)
					);
			}
		}
		assertEquals(List.of(), legacy, "These mappings write the legacy source or type: write forEachRowOf, or no table");
	}

	@Test
	void everyConnectorIsDocumented() throws IOException {
		final List<String> invalid = new ArrayList<>();
		try (Stream<Path> files = Files.walk(CONNECTOR_DIRECTORY)) {
			for (final Path file : files.filter(file -> file.toString().toLowerCase().endsWith(".yaml")).sorted().toList()) {
				if (!isConnector(file)) {
					continue;
				}
				final String information = RawConnectorLibraryParser.OBJECT_MAPPER.readTree(file.toFile())
					.path("connector")
					.path("information")
					.asText();
				if (!INFORMATION.matcher(information).matches()) {
					invalid.add(file + ": the information must be one sentence of 90 to 170 characters");
				}
				final Path documentation = file.resolveSibling(file.getFileName().toString().replaceFirst("\\.yaml$", ".md"));
				if (!Files.isRegularFile(documentation)) {
					invalid.add(documentation + ": missing");
					continue;
				}
				final String markdown = Files.readString(documentation);
				if (markdown.isBlank() || markdown.startsWith("#") || markdown.startsWith("---")) {
					invalid.add(documentation + ": must start with an introduction, without title or front matter");
				}
				GENERATED_HEADING.matcher(markdown)
					.results()
					.forEach(match -> invalid.add(documentation + ": " + match.group().trim()));
				CONNECTOR_LINK.matcher(markdown)
					.results()
					.filter(match -> !Files.isRegularFile(file.resolveSibling(match.group(1) + ".yaml")))
					.forEach(match -> invalid.add(documentation + ": no connector " + match.group(1)));
			}
		}
		assertEquals(List.of(), invalid, "These connectors are not documented as in develop/documentation.md");
	}

	@Test
	void everyAwkScriptCompiles() {
		// An engine as the awk source builds it, with the MetricsHub functions; the awk compute has the utility engine
		final Awk sourceEngine = AwkExecutor.newAwk(null, MetricsHubExtensionForJawk.builder().build());
		final List<String> compiled = new ArrayList<>();
		final List<String> failures = new ArrayList<>();
		connectorStore
			.getStore()
			.forEach((connectorId, connector) ->
				ContentTypeCheck.forEachSource(connector, source -> {
					final String where = connectorId + " " + source.getKey();
					if (source instanceof JawkSource jawkSource) {
						compile(connector, jawkSource.getScript(), sourceEngine, where, compiled, failures);
					}
					// The computes of each entry of an executeForEachEntryOf, then those of the source
					final List<Compute> computes = new ArrayList<>(source.getEntryComputes());
					if (source.getComputes() != null) {
						computes.addAll(source.getComputes());
					}
					for (final Compute compute : computes) {
						if (compute instanceof org.metricshub.engine.connector.model.monitor.task.source.compute.Awk awk) {
							compile(connector, awk.getScript(), AwkExecutor.getUtilityEngine(), where, compiled, failures);
						}
					}
				})
			);
		assertEquals(List.of(), failures, "The AWK scripts of these sources do not compile");
		assertFalse(compiled.isEmpty(), "The library has AWK scripts");
	}

	/** Compiles a script as the run does: the embedded file the property references, or the property itself. */
	private static void compile(
		final Connector connector,
		final String script,
		final Awk engine,
		final String where,
		final List<String> compiled,
		final List<String> failures
	) {
		compiled.add(where);
		try {
			engine.compile(
				MetricsHubConstants.FILE_PATTERN.matcher(script).find()
					? EmbeddedFileHelper.findEmbeddedFile(script, connector.getEmbeddedFiles(), "n/a", where)
						.orElseThrow()
						.getContentAsString()
					: script
			);
		} catch (Exception e) {
			failures.add(where + ": " + e.getMessage());
		}
	}
}

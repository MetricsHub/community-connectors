package org.metricshub.connector.it;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.metricshub.engine.client.ClientsExecutor;
import org.metricshub.engine.common.helpers.MetricsHubConstants;
import org.metricshub.engine.connector.model.Connector;
import org.metricshub.engine.connector.model.common.DeviceKind;
import org.metricshub.engine.connector.model.monitor.task.source.ListFilesSource;
import org.metricshub.engine.connector.model.monitor.task.source.Source;
import org.metricshub.engine.extension.ExtensionManager;
import org.metricshub.engine.extension.IFileTransportExtension;
import org.metricshub.engine.strategy.source.SourceResult;
import org.metricshub.engine.strategy.source.file.FileEntry;
import org.metricshub.engine.strategy.source.file.FileQuery;
import org.metricshub.engine.strategy.source.file.FileTransport;
import org.metricshub.engine.strategy.source.file.ReadResult;
import org.metricshub.engine.strategy.tool.ToolStrategy;
import org.metricshub.engine.telemetry.MonitorFactory;
import org.metricshub.engine.telemetry.TelemetryManager;
import org.metricshub.extension.emulation.EmulationExtension;
import org.metricshub.extension.jawk.JawkSourceExtension;

/**
 * Runs the package and kernel module tools of the Linux connector on the outputs recorded on several distributions,
 * and compares their results with <code>expected.txt</code>. Each heading of that file is the call to make: the name
 * of the tool, then its arguments.
 * <p>
 * The emulation does not replay the <code>listFiles</code> sources: this test does, from <code>files.txt</code>.
 */
class LinuxToolsIT {

	private static final String CALL = "#### ";

	@ParameterizedTest
	@ValueSource(strings = { "debian", "rocky", "fedora", "suse", "dsm" })
	void testTools(final String distribution) throws Exception {
		final String resource = "LinuxTools/" + distribution;
		final TelemetryManager telemetryManager = new EmulationITBase(resource).getTelemetryManager();
		final String expected = Files.readString(Path.of("src/it/resources", resource, "expected/expected.txt"))
			.replace("\r\n", "\n");

		final StringBuilder actual = new StringBuilder();
		expected
			.lines()
			.filter(line -> line.startsWith(CALL))
			.forEach(call -> actual.append(call).append('\n').append(run(telemetryManager, resource, call)).append('\n'));

		assertEquals(expected, actual.toString());
	}

	/**
	 * Runs a tool as the agent does.
	 *
	 * @param telemetryManager The host, whose commands are replayed
	 * @param resource         The folder of the recordings
	 * @param call             The heading of the call, such as <code>#### packageDetails path=/bin/ls files=none</code>
	 * @return the text of the tool, the rows of its table, or the error that the assistant gets
	 */
	private static String run(final TelemetryManager telemetryManager, final String resource, final String call) {
		final String[] words = call.substring(CALL.length()).split(" ");
		final Map<String, String> arguments = new HashMap<>();
		for (int i = 1; i < words.length; i++) {
			final String[] argument = words[i].split("=", 2);
			arguments.put(argument[0], argument[1]);
		}

		// The engine reports the duration of the tool on the monitor of the host
		final long time = System.currentTimeMillis();
		MonitorFactory.builder()
			.telemetryManager(telemetryManager)
			.discoveryTime(time)
			.keys(new HashSet<>(Set.of(MetricsHubConstants.HOST_NAME)))
			.build()
			.createEndpointHostMonitor();

		final Connector connector = telemetryManager.getConnectorStore().getStore().get("Linux");
		final ToolStrategy strategy = ToolStrategy.builder()
			.telemetryManager(telemetryManager)
			.strategyTime(time)
			.clientsExecutor(new ClientsExecutor(telemetryManager))
			.extensionManager(
				ExtensionManager.builder()
					.withProtocolExtensions(List.of(new FileEmulationExtension(resource)))
					.withCompositeSourceScriptExtensions(List.of(new JawkSourceExtension()))
					.build()
			)
			.connector(connector)
			.toolName(words[0])
			.arguments(arguments)
			.build();
		strategy.run();

		final SourceResult result = strategy.getResult();
		if (result.isFailed()) {
			return "Error: " + result.getError() + "\n";
		}
		if (connector.getTools().get(words[0]).isTextResult()) {
			return result.asText().stripTrailing() + "\n";
		}
		final StringBuilder table = new StringBuilder();
		result.getTable().forEach(row -> table.append(String.join(" | ", row).stripTrailing()).append('\n'));
		return table.toString();
	}

	/**
	 * The emulation, which also lists the files of <code>emulation/files.txt</code>: on each line, the modification time
	 * of a file, in seconds since the epoch, and its path. Without it, the host has no SFTP.
	 */
	private static class FileEmulationExtension extends EmulationExtension implements IFileTransportExtension {

		private final Path files;

		FileEmulationExtension(final String resource) {
			files = Path.of("src/it/resources", resource, "emulation/files.txt");
		}

		@Override
		public Set<Class<? extends Source>> getSupportedSources() {
			return Stream.concat(super.getSupportedSources().stream(), Stream.of(ListFilesSource.class)).collect(
				Collectors.toSet()
			);
		}

		@Override
		public FileTransport openFileTransport(final TelemetryManager telemetryManager) throws IOException {
			final List<String> lines = Files.readAllLines(files);
			return new FileTransport() {
				@Override
				public DeviceKind hostType() {
					return DeviceKind.LINUX;
				}

				@Override
				public List<FileEntry> list(final FileQuery query) {
					final Pattern path = Pattern.compile(
						"\\Q" + query.pattern().fullPattern().replace("*", "\\E[^/]*\\Q") + "\\E"
					);
					return lines
						.stream()
						.map(line -> line.split(" ", 2))
						.filter(file -> path.matcher(file[1]).matches())
						.map(file ->
							new FileEntry(
								file[1],
								file[1].substring(file[1].lastIndexOf('/') + 1),
								1,
								Long.valueOf(file[0]),
								null,
								null,
								null
							)
						)
						.toList();
				}

				@Override
				public Optional<ReadResult> read(final String path, final long offset, final int length) {
					return Optional.empty();
				}
			};
		}
	}
}

package org.metricshub.connector.it;

import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.MethodSource;
import org.metricshub.it.job.ExpectedResult;
import org.metricshub.it.job.ITJobUtils;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;

/**
 * Replays the recorded data of every folder of <code>src/it/resources</code> that has an
 * <code>expected/expected.yaml</code>, and verifies the result. To test a connector, add its folder: no Java code is
 * needed.
 * <ul>
 * <li><code>-Dfixture=MIB2,MIB2Linux</code> replays only these folders.</li>
 * <li><code>-DwriteExpected</code> writes their <code>expected.yaml</code> first.</li>
 * </ul>
 */
class ConnectorReplayIT {

	/**
	 * @return The names of the folders to replay
	 * @throws IOException When the folders cannot be listed
	 */
	static List<String> fixtures() throws IOException {
		final String selected = System.getProperty("fixture");
		if (selected != null) {
			return List.of(selected.split(","));
		}
		try (var directories = Files.list(Path.of("src/it/resources"))) {
			return directories
				.filter(directory -> Files.exists(directory.resolve("expected/expected.yaml")))
				.map(directory -> directory.getFileName().toString())
				.sorted()
				.toList();
		}
	}

	@ParameterizedTest(name = "{0}")
	@MethodSource("fixtures")
	void testReplay(final String fixture) throws Exception {
		final String expected = fixture + "/expected/expected.yaml";
		if (System.getProperty("writeExpected") != null) {
			ExpectedResult.write(Path.of(ITJobUtils.getItResourcePath(expected)), () -> {
				final var job = new EmulationITBase(fixture);
				job.executeStrategies();
				return job.getTelemetryManager();
			});
		}
		final var job = new EmulationITBase(fixture);
		assertDoesNotThrow(() -> { job.executeStrategies(); }, fixture);
		job.verifyExpected(expected);
	}
}

package org.metricshub.connector.it;

import org.junit.jupiter.api.Test;
import org.metricshub.it.job.ExpectedResult;
import org.metricshub.it.job.ITJobUtils;

import java.nio.file.Path;

/**
 * Base class for connector integration tests using recorded data replay.
 * Each connector gets its own subclass to minimize merge conflicts
 * and provide clear JUnit output per connector.
 */
abstract class AbstractConnectorReplayIT {

	private final String connectorId;

	/**
	 * @param connectorId The identifier of the connector to test, also the name of its fixture folder
	 */
	protected AbstractConnectorReplayIT(final String connectorId) {
		this.connectorId = connectorId;
	}

	/**
	 * Replays recorded data for the connector and verifies the expected results. With <code>-DwriteExpected</code>,
	 * writes <code>expected.yaml</code> first.
	 *
	 * @throws Exception In case of any errors during the test execution
	 */
	@Test
	void testReplay() throws Exception {
		final String expected = connectorId + "/expected/expected.yaml";
		if (System.getProperty("writeExpected") != null) {
			ExpectedResult.write(Path.of(ITJobUtils.getItResourcePath(expected)), () -> {
				final var job = new EmulationITBase(connectorId);
				job.executeStrategies();
				return job.getTelemetryManager();
			});
		}
		new EmulationITBase(connectorId)
			.executeStrategies()
			.verifyExpected(expected);
	}
}

package org.metricshub.connector.it;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

import org.junit.jupiter.api.Test;

/**
 * Replays the Rpi connector against a synthetic cool board that does not ask its fan to run: the fan has no speed, not 0 RPM,
 * which would raise an alert.
 */
class RpiFanStoppedIT extends AbstractConnectorReplayIT {

	RpiFanStoppedIT() {
		super("RpiFanStopped");
	}

	/**
	 * The replay ignores the metrics that expected.json does not list: check that the speed is absent.
	 */
	@Test
	void testStoppedFanHasNoSpeed() throws Exception {
		final var job = new EmulationITBase("RpiFanStopped");
		job.executeStrategies();
		final var fans = job.getTelemetryManager().getMonitors().get("fan").values();
		assertEquals(1, fans.size());
		fans.forEach(fan -> assertNull(fan.getMetrics().get("hw.fan.speed")));
	}
}

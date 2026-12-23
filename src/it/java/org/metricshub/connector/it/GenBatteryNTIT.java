package org.metricshub.connector.it;

import static org.junit.jupiter.api.condition.OS.WINDOWS;

import org.junit.jupiter.api.condition.EnabledOnOs;

/**
 * Replays the GenBatteryNT connector against synthetic batteries, one of which is expected to fail (Pred Fail).
 * Its service criterion only runs on Windows.
 */
@EnabledOnOs(WINDOWS)
class GenBatteryNTIT extends AbstractConnectorReplayIT {

	GenBatteryNTIT() {
		super("GenBatteryNT");
	}
}

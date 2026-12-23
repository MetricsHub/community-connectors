package org.metricshub.connector.it;

/**
 * Replays the LinuxMultipath connector against synthetic devices: one with a failed path, one without any path left.
 */
class LinuxMultipathIT extends AbstractConnectorReplayIT {

	LinuxMultipathIT() {
		super("LinuxMultipath");
	}
}

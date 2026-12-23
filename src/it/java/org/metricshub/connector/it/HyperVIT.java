package org.metricshub.connector.it;

/**
 * Replays the HyperV connector against synthetic virtual machines, two of which have the same name.
 */
class HyperVIT extends AbstractConnectorReplayIT {

	HyperVIT() {
		super("HyperV");
	}
}

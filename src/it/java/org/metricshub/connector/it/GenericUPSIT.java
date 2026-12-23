package org.metricshub.connector.it;

/**
 * Replays the GenericUPS connector against a synthetic UPS without a name, with two active alarms: a test in progress, which is
 * normal, and an input out of tolerance, which is degraded.
 */
class GenericUPSIT extends AbstractConnectorReplayIT {

	GenericUPSIT() {
		super("GenericUPS");
	}
}

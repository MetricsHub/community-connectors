package org.metricshub.connector.it;

/**
 * Automatic detection on a synthetic router that has sensors but no ENTITY-MIB: MIB2 is selected, not MIB2Router, whose ports
 * would have no enclosure.
 */
class MIB2RouterNoEntityMibIT extends AbstractConnectorReplayIT {

	MIB2RouterNoEntityMibIT() {
		super("MIB2RouterNoEntityMib");
	}
}

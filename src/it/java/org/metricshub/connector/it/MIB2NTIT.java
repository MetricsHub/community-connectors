package org.metricshub.connector.it;

/**
 * Replays the MIB2NT connector against synthetic Windows adapters: network cards, virtual adapters of Microsoft, and filter
 * drivers whose name is in hexadecimal because it has an accented character.
 */
class MIB2NTIT extends AbstractConnectorReplayIT {

	MIB2NTIT() {
		super("MIB2NT");
	}
}

package org.metricshub.connector.it;

/**
 * Replays the MIB2Linux connector against a synthetic agent that gives the model of the PCI card as the description of the
 * interface (Net-SNMP built with the PCI library), a VLAN interface and an interface without ifName.
 */
class MIB2LinuxIT extends AbstractConnectorReplayIT {

	MIB2LinuxIT() {
		super("MIB2Linux");
	}
}

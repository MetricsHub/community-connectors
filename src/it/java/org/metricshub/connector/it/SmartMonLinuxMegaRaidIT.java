package org.metricshub.connector.it;

/**
 * Replays SmartMonLinux against a synthetic MegaRAID host where smartd finds SMART-capable disks only as /dev/bus/0
 * [megaraid_disk_NN], which smartctlAll.sh skips: the connector must not be detected, rather than detected with no disk.
 */
class SmartMonLinuxMegaRaidIT extends AbstractConnectorReplayIT {

	SmartMonLinuxMegaRaidIT() {
		super("SmartMonLinuxMegaRaid");
	}
}

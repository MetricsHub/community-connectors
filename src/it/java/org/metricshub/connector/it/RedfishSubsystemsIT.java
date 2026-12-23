package org.metricshub.connector.it;

/**
 * Replays the Redfish connector against a service modelled on the DMTF mockup public-rackmount1 (issue #647):
 * <ul>
 * <li>two systems whose components have the same IDs,</li>
 * <li>a chassis with ThermalSubsystem, PowerSubsystem and Sensors only,</li>
 * <li>a chassis that also has the deprecated Thermal and Power: the new resources are not read,</li>
 * <li>a chassis whose tachometers are only in Sensors, as OpenBMC serves them, and one without any sensor,</li>
 * <li>drives that Storage, the chassis and SimpleStorage describe at the same time,</li>
 * <li>a sensor whose answer is not JSON: the others are still read.</li>
 * </ul>
 */
class RedfishSubsystemsIT extends AbstractConnectorReplayIT {

	RedfishSubsystemsIT() {
		super("RedfishSubsystems");
	}
}

package org.metricshub.connector.it;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.metricshub.engine.telemetry.metric.NumberMetric;
import org.metricshub.extension.emulation.EmulationConfiguration;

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

	private static final String DISK_ID = "Redfish_physical_disk_/redfish/v1/Systems/437XR1138R2/Storage/1/Drives/D1";
	private static final String SIMPLE_ID = "Redfish_physical_disk_/redfish/v1/Systems/437XR1138R2/SimpleStorage/1#/Devices/SASBay1";

	RedfishSubsystemsIT() {
		super("RedfishSubsystems");
	}

	// Keep the same agent across discovery cycles. The emulator reads a response file on each GET.
	private static EmulationITBase prepareReplay(final Path http) throws IOException {
		final var job = new EmulationITBase("RedfishSubsystems");
		final var configs = job.getTelemetryManager().getHostConfiguration().getConfigurations();
		final var config = (EmulationConfiguration) configs.get(EmulationConfiguration.class);
		try (var files = Files.newDirectoryStream(Path.of(config.getHttp().getDirectory()))) {
			for (final Path file : files) {
				Files.copy(file, http.resolve(file.getFileName()));
			}
		}
		config.getHttp().setDirectory(http.toString());
		return job;
	}

	@ParameterizedTest
	@CsvSource({
		"Systems-437XR1138R2-Storage-1.json, <html>Busy</html>",
		"Systems-437XR1138R2-Storage.json, '{\"Members@odata.count\":0,\"Members\":[]}'"
	})
	void missingControllerDoesNotCreateSimpleStorageDuplicate(
		final String file, final String response, @TempDir final Path http
	) throws Exception {
		final var job = prepareReplay(http);
		job.executeStrategies();
		final Path resource = http.resolve(file);
		final String original = Files.readString(resource);
		Files.writeString(resource, response);
		job.executeStrategies();
		assertNoDuplicate(job);

		// A duplicate created during the outage would now remain as a missing disk.
		Files.writeString(resource, original);
		job.executeStrategies();
		assertNoDuplicate(job);
	}

	private static void assertNoDuplicate(final EmulationITBase job) {
		assertPresent(job, "physical_disk", DISK_ID, 1);
		final var disks = job.getTelemetryManager().findMonitorsByType("physical_disk");
		assertFalse(disks.containsKey(SIMPLE_ID));
		assertFalse(disks.containsKey("Redfish_physical_disk_/redfish/v1/Chassis/1U/Drives/D1"));
	}

	@Test
	void emptyControllerAllowsSimpleStorageFallback(@TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		Files.writeString(http.resolve("Systems-437XR1138R2-Storage-1.json"), "{\"Id\":\"1\",\"Drives\":[]}");
		Files.writeString(http.resolve("Chassis-1U-Drives-D1.json"), "{\"Id\":\"D1\",\"Status\":{\"State\":\"Absent\"}}");
		job.executeStrategies();
		assertPresent(job, "physical_disk", SIMPLE_ID, 1);
	}

	@Test
	void chassisReportsFailureUnderOriginalDiskId(@TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		job.executeStrategies();
		final var telemetry = job.getTelemetryManager();
		final String status = "hw.status{hw.type=\"physical_disk\"}";
		assertEquals("ok", telemetry.findMonitorByTypeAndId("physical_disk", DISK_ID).getMetric(status).getValue());

		Files.delete(http.resolve("Systems-437XR1138R2-Storage-1.json"));
		final Path alias = http.resolve("Chassis-1U-Drives-D1.json");
		Files.writeString(alias, Files.readString(alias).replace("\"OK\"", "\"Critical\""));
		job.executeStrategies();
		assertEquals("failed", telemetry.findMonitorByTypeAndId("physical_disk", DISK_ID).getMetric(status).getValue());
		assertNoDuplicate(job);
	}

	@Test
	void absentFanDoesNotExposeItsSecondaryTachometer(@TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		final Path fan = http.resolve("Chassis-1U-ThermalSubsystem-Fans-Bay1.json");
		Files.writeString(fan, Files.readString(fan).replace("\"Enabled\"", "\"Absent\""));
		job.executeStrategies();
		final var fans = job.getTelemetryManager().findMonitorsByType("fan");
		assertFalse(fans.containsKey("Redfish_fan_/redfish/v1/Chassis/1U/Sensors/FanBay1Rotor2"));
	}

	@Test
	void missingPowerSupplyIsDetectedDespiteBusyTemperatureSensor(@TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		job.executeStrategies();
		final String id = "Redfish_power_supply_/redfish/v1/Chassis/2U/Power#/PowerSupplies/0";
		assertPresent(job, "power_supply", id, 1);
		Files.writeString(http.resolve("Chassis-2U-Power.json"), "{\"PowerSupplies\":[]}");
		job.executeStrategies();
		assertPresent(job, "power_supply", id, 0);
	}

	@Test
	void undeclaredMemoryCollectionDoesNotMaskRemoval(@TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		job.executeStrategies();
		final String id = "Redfish_memory_/redfish/v1/Systems/437XR1138R3/Memory/DIMM1";
		assertPresent(job, "memory", id, 1);
		final Path system = http.resolve("Systems-437XR1138R3.json");
		final ObjectNode node = new ObjectMapper().readValue(system.toFile(), ObjectNode.class);
		node.remove("Memory");
		Files.writeString(system, node.toString());
		Files.delete(http.resolve("Systems-437XR1138R3-Memory.json"));
		job.executeStrategies();
		assertPresent(job, "memory", id, 0);
		assertPresent(job, "memory", "Redfish_memory_/redfish/v1/Systems/437XR1138R2/Memory/DIMM1", 1);
	}

	private static void assertPresent(final EmulationITBase job, final String type, final String id, final double expected) {
		final var monitor = job.getTelemetryManager().findMonitorByTypeAndId(type, id);
		assertNotNull(monitor, id);
		final String metric = "hw.status{hw.type=\"" + type + "\", state=\"present\"}";
		assertEquals(expected, monitor.getMetric(metric, NumberMetric.class).getValue(), id);
	}
}

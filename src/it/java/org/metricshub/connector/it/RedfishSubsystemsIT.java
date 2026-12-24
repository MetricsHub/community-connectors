package org.metricshub.connector.it;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertTrue;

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
	private static final String SIMPLE_DRIVE_3 = "Redfish_physical_disk_/redfish/v1/Systems/437XR1138R2/SimpleStorage/2#/Devices/Drive3";
	private static final String CPU_PATH = "/redfish/v1/Systems/437XR1138R2/Processors/CPU1";
	private static final String BUSY = "<html>Busy</html>";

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
		"Systems-437XR1138R2-Storage-1.json, '{\"Id\":\"1\",\"Drives\":[]}'",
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
	void unreadableEmptySlotDoesNotDisableSimpleStorage(@TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		Files.writeString(http.resolve("Systems-437XR1138R2-Storage-1.json"),
			"{\"Id\":\"1\",\"Drives\":[{\"@odata.id\":\"/redfish/v1/Systems/437XR1138R2/Storage/1/Drives/D4\"}]}");
		Files.writeString(http.resolve("Chassis-1U-Drives-D1.json"), "{\"Id\":\"D1\",\"Status\":{\"State\":\"Absent\"}}");
		final Path slot = http.resolve("Systems-437XR1138R2-Storage-1-Drives-D4.json");
		final String empty = Files.readString(slot);
		job.executeStrategies();
		assertPresent(job, "physical_disk", SIMPLE_ID, 1);
		job.executeCollect();

		Files.writeString(slot, BUSY);
		job.executeStrategies();
		job.executeCollect();

		Files.writeString(slot, empty);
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
	void driveThatMissedTheDiscoveryIsStillCollected(@TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		job.executeStrategies();
		final Path drive = http.resolve("Chassis-1U-Drives-D2.json");
		final String original = Files.readString(drive);
		Files.delete(drive);
		job.executeStrategies();

		Files.writeString(drive, original.replace("\"Warning\"", "\"Critical\""));
		job.executeCollect();
		assertStatus(job, "physical_disk", "/redfish/v1/Chassis/1U/Drives/D2", "failed");
	}

	@ParameterizedTest
	@CsvSource({
		"Chassis-1U.json, /redfish/v1/Chassis/1U/Drives/D3",
		"Chassis-1U-Drives-D2.json, /redfish/v1/Chassis/1U/Drives/D3",
		"Systems-437XR1138R2-SimpleStorage.json, /redfish/v1/Systems/437XR1138R2/SimpleStorage/2#/Devices/SATADOM",
		"Systems-437XR1138R2-SimpleStorage-2.json, /redfish/v1/Systems/437XR1138R2/SimpleStorage/2#/Devices/SATADOM"
	})
	void answerThatIsNotJsonRemovesNoDisk(final String file, final String id, @TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		job.executeStrategies();
		Files.writeString(http.resolve(file), BUSY);
		job.executeStrategies();
		assertPresent(job, "physical_disk", "Redfish_physical_disk_" + id, 1);
	}

	@Test
	void emptySlotReleasesTheSimpleStorageDevice(@TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		job.executeStrategies();
		assertFalse(job.getTelemetryManager().findMonitorsByType("physical_disk").containsKey(SIMPLE_DRIVE_3));
		Files.writeString(http.resolve("Chassis-1U-Drives-D3.json"), "{\"Id\":\"D3\",\"Status\":{\"State\":\"Absent\"}}");
		job.executeStrategies();
		assertPresent(job, "physical_disk", SIMPLE_DRIVE_3, 1);
	}

	@Test
	void driveGoneForADayReleasesTheSimpleStorageDevice(@TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		job.executeStrategies();
		final Path chassis = http.resolve("Chassis-1U.json");
		final ObjectNode node = new ObjectMapper().readValue(chassis.toFile(), ObjectNode.class);
		((ObjectNode) node.get("Links")).remove("Drives");
		Files.writeString(chassis, node.toString());
		for (int discovery = 1; discovery <= 25; discovery++) {
			job.executeStrategies();
		}
		assertFalse(job.getTelemetryManager().findMonitorsByType("physical_disk").containsKey(SIMPLE_DRIVE_3));
		job.executeStrategies();
		assertPresent(job, "physical_disk", SIMPLE_DRIVE_3, 1);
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
	void busyPowerResourceKeepsItsVoltages(@TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		// Without this, the discovery is partial and no voltage is ever removed
		Files.writeString(http.resolve("Chassis-1U-Sensors-BusyTemp.json"), "{\"Name\":\"Busy\",\"ReadingType\":\"Temperature\"}");
		job.executeStrategies();
		Files.writeString(http.resolve("Chassis-2U-Power.json"), BUSY);
		job.executeStrategies();
		final var voltages = job.getTelemetryManager().findMonitorsByType("voltage");
		assertTrue(voltages.containsKey("Redfish_voltage_/redfish/v1/Chassis/2U/Power#/Voltages/0"), voltages.keySet()::toString);
	}

	@Test
	void busySystemDoesNotHideTheCpuOfAnother(@TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		job.executeStrategies();
		assertStatus(job, "cpu", CPU_PATH, "ok");
		Files.writeString(http.resolve("Systems-437XR1138R3.json"), BUSY);
		final Path cpu = http.resolve("Systems-437XR1138R2-Processors-CPU1.json");
		Files.writeString(cpu, Files.readString(cpu).replace("\"OK\"", "\"Critical\""));
		job.executeCollect();
		assertStatus(job, "cpu", CPU_PATH, "failed");
	}

	@Test
	void collectionsAreReadWhereTheSystemDeclaresThem(@TempDir final Path http) throws Exception {
		final var job = prepareReplay(http);
		for (final String file : new String[] { "image.yaml", "Systems-437XR1138R2.json" }) {
			final Path path = http.resolve(file);
			Files.writeString(path, Files.readString(path).replaceAll("(437XR1138R2/)(Processors|Memory|EthernetInterfaces)(?=[\"\\s])", "$1Other$2"));
		}
		job.executeStrategies();
		assertStatus(job, "cpu", CPU_PATH, "ok");
		assertStatus(job, "memory", "/redfish/v1/Systems/437XR1138R2/Memory/DIMM1", "ok");
		assertStatus(job, "network", "/redfish/v1/Systems/437XR1138R2/EthernetInterfaces/1", "ok");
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

	private static void assertStatus(final EmulationITBase job, final String type, final String path, final String expected) {
		final var monitor = job.getTelemetryManager().findMonitorByTypeAndId(type, "Redfish_" + type + "_" + path);
		assertNotNull(monitor, path);
		assertEquals(expected, monitor.getMetric("hw.status{hw.type=\"" + type + "\"}").getValue(), path);
	}

	private static void assertPresent(final EmulationITBase job, final String type, final String id, final double expected) {
		final var monitor = job.getTelemetryManager().findMonitorByTypeAndId(type, id);
		assertNotNull(monitor, id);
		final String metric = "hw.status{hw.type=\"" + type + "\", state=\"present\"}";
		assertEquals(expected, monitor.getMetric(metric, NumberMetric.class).getValue(), id);
	}
}

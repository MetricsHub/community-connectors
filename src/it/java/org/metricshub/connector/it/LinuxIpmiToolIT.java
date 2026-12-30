package org.metricshub.connector.it;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.metricshub.engine.awk.AwkExecutor;
import org.metricshub.engine.awk.TableInputSource;
import org.metricshub.engine.common.helpers.JsonHelper;

class LinuxIpmiToolIT extends AbstractConnectorReplayIT {

	private static final Path CONNECTOR = Path.of("src/main/connector/hardware/ipmi/LinuxIpmiTool");
	private static final Path SAMPLES = Path.of("src/it/resources/LinuxIpmiTool/discrete");

	LinuxIpmiToolIT() {
		super("LinuxIpmiTool");
	}

	@Test
	void discreteCoolingAndPowerFaults() throws Exception {
		final var sensors = replay("cooling");
		final var cooling = row(sensors, "Enclosure", "");
		assertTrue(cooling.get(4).contains("degraded|"));
		assertTrue(cooling.get(5).contains("Fan 7: Degraded"));
		assertTrue(cooling.get(5).contains("Fans: redundancy lost"));
		assertFalse(cooling.get(5).contains("Fan 8: Degraded"));
		final var fan = row(sensors, "Fan Device", "System Board 7 - Fan 7");
		assertEquals("degraded|", fan.get(6));
		assertEquals(0.149, Double.parseDouble(fan.get(9)), 1e-9);
		assertEquals("ok|", row(sensors, "Fan Device", "System Board 8 - Fan 8").get(6));
		assertEquals("degraded|", row(sensors, "Redundancy", "System Board 9 - Fans").get(6));

		final var power = replay("power");
		assertEquals("degraded|", row(power, "Redundancy", "System Board 1 - PS Redundancy").get(6));
		assertTrue(row(power, "Enclosure", "").get(5).contains("PS Redundancy: redundancy lost"));
		assertTrue(row(power, "Power Supply", "1").get(6).matches("(ok[|])+"));
		final var second = row(power, "Power Supply", "2");
		assertTrue(second.get(6).contains("failed|"));
		assertEquals("Status: Failed -", second.get(7).trim());
		assertEquals("Monitored by sensors: Status", second.get(8).trim());
	}

	@Test
	void deassertionHistoryDoesNotTriggerFaults() throws Exception {
		final var cleared = replay("cleared");
		assertTrue(row(cleared, "Battery", "0").get(6).matches("(ok[|])+"));
		assertTrue(row(cleared, "Power Supply", "87").get(6).matches("(ok[|])+"));
	}

	@Test
	void instantaneousPower() throws Exception {
		final var script = Files.readString(CONNECTOR.resolve("dcmi_power.awk"));
		final var header = "    Instantaneous power reading:                    ";
		assertEquals("57", AwkExecutor.executeAwk(script, header + "57 Watts\n    Average power reading: 46 Watts\n"));
		assertEquals("0", AwkExecutor.executeAwk(script, header + "0 Watts\r\n"));
		assertEquals("12.5", AwkExecutor.executeAwk(script, header + "12.5\twatts\n"));
		assertEquals("", AwkExecutor.executeAwk(script, header + "11 Watts\n  Power reading state is: deactivated\n"));
		assertEquals("", AwkExecutor.executeAwk(script, header + "N/A Watts\n"));
		assertEquals("", AwkExecutor.executeAwk(script, "DCMI request failed\n"));
	}

	@Test
	void diskSizeRequiresUniqueIdentity() throws Exception {
		final var disk = List.of("disk", "AB1", "Vendor", "Model", "2048", "C3 P1I Bay 1");
		final var bay = List.of("Disk or Disk Bay", "Bay 1", "Bay 1", "", "", "", "failed|", "Fault", "Monitored by sensors: C3 P1I Bay 1");
		final var script = Files.readString(CONNECTOR.resolve("merge_inventory.awk"));
		for (final var input : List.of(List.of(bay), List.of(disk, bay), List.of(disk, disk, bay))) {
			final var rows = AwkExecutor.executeAwkToTable(
				script,
				new TableInputSource(input),
				AwkExecutor.getUtilityEngine(),
				Map.of()
			);
			final var result = row(rows, "Disk or Disk Bay", "Bay 1");
			assertEquals("failed|", result.get(6));
			assertEquals(input.size() == 2 ? "1048576" : "", result.get(9));
		}
	}

	@Test
	void directBmcWithoutSsh() throws Exception {
		final var replay = new EmulationITBase("LinuxIpmiTool/oob");
		replay.executeStrategies();
		final var monitors = JsonHelper.buildObjectMapper().readTree(replay.getTelemetryManager().toJson()).path("monitors");
		int failedSupplies = 0;
		for (final var monitor : monitors) {
			final var attributes = monitor.path("attributes");
			final var connector = attributes.path("connector_id").asText();
			assertFalse("IpmiTool".equals(connector), "Duplicate native IPMI connector");
			if (!"LinuxIpmiTool".equals(connector)) {
				continue;
			}
			assertFalse("linux_memory".equals(attributes.path("id").asText()));
			if ("power_supply".equals(monitor.path("type").asText()) && "2".equals(attributes.path("id").asText())) {
				final var status = monitor.path("metrics").path("hw.status{hw.type=\"power_supply\"}");
				assertEquals("failed", status.path("value").asText());
				failedSupplies++;
			}
		}
		assertEquals(1, failedSupplies, "The native fixture has one overheated power supply");
	}

	private static List<List<String>> replay(final String sample) throws Exception {
		final var engine = AwkExecutor.getUtilityEngine();
		var rows = AwkExecutor.executeAwkToTable(
			Files.readString(CONNECTOR.resolve("sdr_formatter.awk")),
			Files.readString(SAMPLES.resolve(sample + ".txt")),
			engine,
			Map.of()
		);
		for (final String script : List.of("translateIpmi.awk", "interpret_sensors.awk", "merge_inventory.awk")) {
			rows = AwkExecutor.executeAwkToTable(
				Files.readString(CONNECTOR.resolve(script)),
				new TableInputSource(rows),
				engine,
				Map.of()
			);
		}
		return rows;
	}

	private static List<String> row(final List<List<String>> rows, final String type, final String id) {
		final var matches = rows.stream().filter(r -> type.equals(r.get(0)) && id.equals(r.get(1))).toList();
		assertEquals(1, matches.size(), type + " " + id);
		return matches.getFirst();
	}
}

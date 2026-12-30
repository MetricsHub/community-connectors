package org.metricshub.connector.it;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.metricshub.engine.awk.AwkExecutor;
import org.metricshub.engine.awk.AwkMemory;

class LmsensorsIT extends AbstractConnectorReplayIT {

	LmsensorsIT() {
		super("Lmsensors");
	}

	@Test
	void ignoresInvalidSpeedWithoutForgettingThatTheFanSpun() throws Exception {
		final String script = Files.readString(Path.of("src/main/connector/hardware/lmsensors/fan.awk"));
		final var memory = new AwkMemory(new HashMap<>(), "fan");
		final List<String> speeds = new ArrayList<>();
		for (int rpm : new int[] { 1250, -1, 0 }) {
			final String input = "it8728-isa-0290\nfan1:\n  fan1_input: " + rpm + "\n  fan1_min: 600\n";
			final var rows = AwkExecutor.executeAwkToTable(script, input, AwkExecutor.getUtilityEngine(), Map.of(), memory);
			speeds.add(rows.getFirst().get(1));
		}
		assertEquals(List.of("1250", "", "0"), speeds);
	}

	@Test
	void skipsImpossibleNct6793TsiSamplesAndKeepsValidReadings() throws Exception {
		final String script = Files.readString(Path.of("src/main/connector/hardware/lmsensors/temperature.awk"));
		final var memory = new AwkMemory(new HashMap<>(), "temperature");
		final List<String> readings = new ArrayList<>();
		for (String value : List.of("3892313.987", "0", "255.875", "42")) {
			final String input = "nct6793-isa-0290\nTSI2_TEMP:\n  temp15_input: " + value + "\n";
			final var rows = AwkExecutor.executeAwkToTable(script, input, AwkExecutor.getUtilityEngine(), Map.of(), memory);
			assertEquals("nct6793-isa-0290-TSI2_TEMP", rows.getFirst().get(0));
			readings.add(rows.getFirst().get(2));
		}
		assertEquals(List.of("", "0", "255.875", "42"), readings);
	}
}

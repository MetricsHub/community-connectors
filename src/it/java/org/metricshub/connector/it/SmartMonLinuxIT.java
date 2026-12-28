package org.metricshub.connector.it;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.condition.OS.LINUX;

import java.nio.charset.StandardCharsets;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledOnOs;

class SmartMonLinuxIT extends AbstractConnectorReplayIT {

	SmartMonLinuxIT() {
		super("SmartMonLinux");
	}

	// The command replay uses recorded output and never runs the collector itself.
	@Test
	@EnabledOnOs(LINUX)
	void skipsJMicronRaidDisksButKeepsUsbBridges() throws Exception {
		final var collector = new ProcessBuilder(
			"sh", "src/main/connector/hardware/SmartMonLinux/smartctlAll.sh",
			"sh src/it/resources/SmartMonLinux/mock-smartd.sh", "echo"
		).redirectErrorStream(true).start();
		final String output = new String(collector.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
		assertEquals(0, collector.waitFor(), output);
		assertEquals("""
			###DEVICE;;/dev/mock1;;-d usbjmicron;;/dev/mock1
			-d usbjmicron -a /dev/mock1
			###ENDDEVICE
			""", output);
	}
}

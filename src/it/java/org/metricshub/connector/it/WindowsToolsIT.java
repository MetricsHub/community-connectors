package org.metricshub.connector.it;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.metricshub.engine.client.ClientsExecutor;
import org.metricshub.engine.common.helpers.MetricsHubConstants;
import org.metricshub.engine.configuration.HostConfiguration;
import org.metricshub.engine.connector.model.ConnectorStore;
import org.metricshub.engine.connector.model.common.DeviceKind;
import org.metricshub.engine.extension.ExtensionManager;
import org.metricshub.engine.strategy.source.SourceResult;
import org.metricshub.engine.strategy.tool.ToolStrategy;
import org.metricshub.engine.telemetry.MonitorFactory;
import org.metricshub.engine.telemetry.TelemetryManager;
import org.metricshub.extension.emulation.EmulationConfiguration;
import org.metricshub.extension.emulation.EmulationExtension;
import org.metricshub.extension.emulation.command.LocalCommandEmulationConfig;
import org.metricshub.extension.emulation.wmi.WmiEmulationConfig;
import org.metricshub.extension.localcommand.LocalCommandConfiguration;
import org.metricshub.extension.wmi.WmiConfiguration;

/**
 * Runs the read-only tools of the Windows connector against made-up answers of three hosts: a Windows 11 client read
 * through WMI (dates in seconds, True and False), a Windows Server 2022 read through WinRM (ISO 8601 dates, true and
 * false) and a Windows Server 2008 R2. The expected
 * tables are in <code>src/it/resources/Windows/expected</code>, one row per line, the cells separated with " | ".
 */
class WindowsToolsIT {

	private static final Path RESOURCES = Path.of("src", "it", "resources", "Windows");

	private static ConnectorStore connectorStore;

	@BeforeAll
	static void loadConnectors() {
		connectorStore = new ConnectorStore(Path.of("src", "main", "connector"));
	}

	@ParameterizedTest(name = "{0}: {1}")
	@CsvSource(
		{
			"client, installedSoftware, installedSoftware, ",
			"client, installedSoftware-filtered, installedSoftware, name=^a;count=1",
			"client, installedSoftware-none, installedSoftware, name=missing",
			"client, drivers, drivers, ",
			"client, drivers-class, drivers, deviceClass=net;name=acme",
			"client, installedFeatures, installedFeatures, ",
			"client, antivirus, antivirus, ",
			"client, firewall, firewall, ",
			"client, firewall-port, firewall, port=8085",
			"client, firewall-rpc, firewall, port=135",
			"client, firewall-name, firewall, name=remote.?desktop;count=1",
			"client, windowsUpdate, windowsUpdate, count=3",
			"server, installedSoftware, installedSoftware, ",
			"server, drivers, drivers, ",
			"server, installedFeatures, installedFeatures, ",
			"server, antivirus, antivirus, ",
			"server, firewall, firewall, ",
			"server, windowsUpdate, windowsUpdate, ",
			"older, installedSoftware, installedSoftware, ",
			"older, antivirus, antivirus, ",
			"older, firewall, firewall, ",
			"older, windowsUpdate, windowsUpdate, "
		}
	)
	void testTool(final String host, final String expected, final String tool, final String arguments) throws IOException {
		final Map<String, String> argumentMap = new HashMap<>();
		if (arguments != null) {
			for (final String argument : arguments.split(";")) {
				final String[] pair = argument.split("=", 2);
				argumentMap.put(pair[0], pair[1]);
			}
		}

		final SourceResult result = run(host, tool, argumentMap);

		assertFalse(result.isFailed(), () -> String.valueOf(result.getError()));
		assertEquals(
			Files.readString(RESOURCES.resolve("expected").resolve(host + "-" + expected + ".txt")).lines().collect(Collectors.joining("\n")),
			result.getTable().stream().map(row -> String.join(" | ", row).stripTrailing()).collect(Collectors.joining("\n"))
		);
	}

	/**
	 * Runs a tool of the Windows connector on an emulated host
	 *
	 * @param host      the directory of the answers of the host
	 * @param tool      the name of the tool
	 * @param arguments the arguments of the tool
	 * @return the result of the tool
	 */
	private static SourceResult run(final String host, final String tool, final Map<String, String> arguments) {
		final String directory = RESOURCES.resolve("emulation").resolve(host).toString();
		final EmulationConfiguration configuration = EmulationConfiguration.builder()
			.hostname(host)
			.wmi(new WmiEmulationConfig(WmiConfiguration.builder().build(), directory + "/wmi"))
			.localcommand(new LocalCommandEmulationConfig(LocalCommandConfiguration.builder().build(), directory + "/command"))
			.build();
		final TelemetryManager telemetryManager = TelemetryManager.builder()
			.connectorStore(connectorStore)
			.hostConfiguration(
				HostConfiguration.builder()
					.hostId(host)
					.hostname(host)
					.hostType(DeviceKind.WINDOWS)
					.configurations(Map.of(EmulationConfiguration.class, configuration))
					.build()
			)
			.build();
		MonitorFactory.builder()
			.telemetryManager(telemetryManager)
			.discoveryTime(System.currentTimeMillis())
			.keys(new HashSet<>(Set.of(MetricsHubConstants.HOST_NAME)))
			.build()
			.createEndpointHostMonitor();
		final ToolStrategy strategy = ToolStrategy.builder()
			.telemetryManager(telemetryManager)
			.strategyTime(System.currentTimeMillis())
			.clientsExecutor(new ClientsExecutor(telemetryManager))
			.extensionManager(ExtensionManager.builder().withProtocolExtensions(List.of(new EmulationExtension())).build())
			.connector(connectorStore.getStore().get("Windows"))
			.toolName(tool)
			.arguments(arguments)
			.build();
		strategy.run();
		return strategy.getResult();
	}
}

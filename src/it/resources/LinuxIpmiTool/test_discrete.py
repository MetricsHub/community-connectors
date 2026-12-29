"""Run with python3 test_discrete.py. Set AWK to the path of jawk to use the Java interpreter."""
from os import environ
from pathlib import Path
from subprocess import check_output


def run_tests(scripts, cases):
    # Standalone awk represents the engine's table cells using SUBSEP.
    sep = "\034"

    def awk(name, data, fs=sep):
        return check_output(
            [environ.get("AWK", "awk"), "-F", fs, "-v", "OFS=" + sep, scripts[name]], input=data, text=True
        )

    def translate(records):
        return awk("translateIpmi", awk("sdr_formatter", records, "\n"))

    def interpret(raw):
        # interpret_sensors sets FS to ';' for text input.
        return awk("interpret_sensors", raw.replace(sep, ";"))

    def row(table, kind):
        found = [line.split(sep) for line in table.split("\n") if line.startswith(kind + sep)]
        assert len(found) == 1, (kind, found)
        return found[0]

    def sensor(name, entity, fields):
        return f"Sensor ID : {name} (0x01)\nEntity ID : {entity}\n{fields}\n\n"

    psu = "10.1 (Power Supply)"
    cpu = "3.1 (Processor)"
    dimm = "32.1 (Memory Device)"
    fan = "29.1 (Fan Device)"
    chassis = "23.0 (System Chassis)"
    records = (
        sensor("PS1", psu, "Sensor Reading : 1h\nStates Asserted : Power Supply\n [Presence detected]\n [Failure detected]")
        + sensor("PS2", "10.2 (Power Supply)", "States Asserted : Power Supply\n [Power Supply AC lost]\nAssertions Enabled : Power Supply")
        + sensor("DIMM1", dimm, "Assertion Events : [Correctable ECC]\nStates Asserted : Memory\n [Uncorrectable ECC]\n [Memory device disabled]")
        + sensor("CPU1", cpu, "Sensor Reading : 0h\nStates Asserted : Processor\n [Thermal Trip]\nAssertions Enabled : Processor")
        + sensor("Intrusion", chassis, "States Asserted : Physical Security\n [General Chassis intrusion]")
        + sensor("FAN1", fan, "States Asserted : Fan\n [Transition to Degraded]")
    )
    native = interpret(translate(records))
    assert "failed|" in row(native, "Power Supply" + sep + "1")[6]
    assert "AC Input Lost" in row(native, "Power Supply" + sep + "2")[7]
    assert row(native, "Fan Device")[6] == "degraded|"
    assert row(native, "Memory Device")[6] == "failed|"
    assert row(native, "Enclosure")[4] == "failed|"
    assert "failed|" in row(native, "Processor")[6]
    with_os = awk("merge_inventory", sep.join(["core", "1", "4100000"]) + "\n" + native)
    assert row(with_os, "Processor")[11] == "4100"
    for kind in ("Memory Device", "Processor"):
        assert row(with_os, kind)[6:9] == row(native, kind)[6:9]

    # Only current readings count, even if a fault appears in the sensor
    # name, history or event masks. A new good reading clears the fault.
    recovered = sensor("PS [Failure detected]", psu, """Sensor Reading : 0h
Assertion Events : Power Supply
 [Failure detected]
States Asserted : Power Supply
 [Presence detected]
Deassertion Events : Power Supply
 [Failure detected]
Assertions Enabled : Power Supply
 [Failure detected]""")
    status = row(interpret(translate(recovered)), "Power Supply")[6]
    assert set(status.rstrip("|").split("|")) == {"ok"}, status
    for missing in ("No Reading", "Not Reading", "Unavailable", "Disabled"):
        assert not translate(sensor("PS1", psu, f"Sensor Reading : {missing}\nStates Asserted : [Failure detected]"))
    assert not translate(sensor("PS1", psu, "Sensor Reading : 1h\nAssertions Enabled : [Failure detected]"))
    assert not translate(sensor("PS1 Power", psu, "States Asserted : Entity Presence\n [Present]"))
    assert not translate(sensor("DIMM2", dimm, "States Asserted : [Device Absent]"))

    # An intervening FRU record must not split one entity into two rows.
    devices = (
        sensor("PS1", psu, "States Asserted : [Presence detected]")
        + "Device ID : PSU\nEntity ID : 10.1 (Power Supply)\nLogical FRU Device : 0ah\n\n"
        + sensor("PS1 AC", psu, "States Asserted : [Power Supply AC lost]")
    )
    inventory = sep.join(["FRU", "FRU Device Description : PS1 (ID 10)", "Product Manufacturer : Vendor"])
    merged = awk("translateIpmi", inventory + "\n" + awk("sdr_formatter", devices, "\n"))
    power = row(interpret(merged), "Power Supply")
    assert power[3] == "Vendor" and "failed|" in power[6]
    only_history = "States Asserted : Power Supply\nAssertion Events : [Failure detected]\nAssertions Enabled : [Failure detected]"
    assert not translate(sensor("PS1", psu, only_history))
    assert row(translate(sensor("FAN1", fan, "Sensor Reading : 0 RPM")), "Fan")[4] == "0"

    # Direct BMC input skips the CLI parser. A secondary inactive state
    # must not suppress a simultaneous hardware error in either order.
    for states in ("CPU=IERR|CPU=Processor Disabled", "CPU=Processor Disabled|CPU=IERR"):
        assert "failed|" in row(interpret("Processor;1;CPU1;;;;" + states + "\n"), "Processor")[6]
    assert "Processor" not in interpret("Processor;1;CPU1;;;;CPU=Processor Disabled\n")
    # Real SDR excerpts contain healthy sensors with the same numeric
    # reading as a faulty peer. Only their present states distinguish them.
    def replay(case):
        current = interpret(translate(cases[case]))
        return awk("merge_inventory", current)

    cooling = row(replay("cooling"), "Enclosure")
    assert set(cooling[4].rstrip("|").split("|")) == {"ok", "degraded"}
    assert "Fan 7: Degraded" in cooling[5] and "Fans: redundancy lost" in cooling[5]
    assert "Fan 8: Degraded" not in cooling[5]

    power = replay("power")
    assert "PS Redundancy: redundancy lost" in row(power, "Enclosure")[5]
    assert set(row(power, "Power Supply" + sep + "1")[6].rstrip("|").split("|")) == {"ok"}
    failure = row(power, "Power Supply" + sep + "2")
    assert "failed|" in failure[6] and failure[7].count("Status: Failed") == 1

    cleared = replay("cleared")
    for kind in ("Battery", "Power Supply"):
        assert set(row(cleared, kind)[6].rstrip("|").split("|")) == {"ok"}
    print("Discrete IPMI checks passed")


if __name__ == "__main__":
    directory = Path(__file__).resolve().parents[3] / "main/connector/hardware/ipmi/LinuxIpmiTool"
    names = ("sdr_formatter", "translateIpmi", "interpret_sensors", "merge_inventory")
    fixtures = Path(__file__).resolve().parent / "discrete"
    run_tests(
        {name: (directory / (name + ".awk")).read_text(encoding="utf-8") for name in names},
        {path.stem: path.read_text(encoding="utf-8") for path in fixtures.glob("*.txt")},
    )

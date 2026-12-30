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

    # Keep thermal margins separate from temperatures and fan control offsets.
    for label, reading, margin in (("P1 Therm Margin", -54, "54"), ("DIMM Thrm Mrgn 1", 0, "0"), ("CPU1 DTS", -44, "44")):
        source = sensor(label, cpu, f"Sensor Reading : {reading} (+/- 0) degrees C")
        assert row(interpret(translate(source)), "Temperature")[4:8] == ["", "", "", margin]
    assert "Temperature" not in interpret("Temperature;e5;Cpu1 Margin;Processor 0;-34;;\n")
    absolute = interpret("Temperature;e4;CPU1 DTS;Processor 0;-4;75;80\n")
    assert row(absolute, "Temperature")[4:8] == ["-4", "75", "80", ""]
    unreadable = interpret("Temperature;e2;P2 Therm Margin;Processor 1;;;;\n")
    assert row(unreadable, "Temperature")[7] == ""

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
    # Both supplies have a Status sensor. The second reports presence and failure.
    assert row(power, "Power Supply" + sep + "1")[8] == failure[8] == "Monitored by sensors: Status"

    cleared = replay("cleared")
    for kind in ("Battery", "Power Supply"):
        assert set(row(cleared, kind)[6].rstrip("|").split("|")) == {"ok"}
    # Speed and duty may both describe one fan. A missing measurement
    # must not become 0 RPM. Other percentage sensors do not describe fans.
    def percent(label, reading):
        return sensor(label, fan, "Sensor Type (Threshold) : Fan (0x04)\nSensor Reading : " + reading)

    duty = percent("Fan 1 DutyCycle", "25.000 (+/- 0) percent")
    speed = percent("Fan 1", "19.60 percent")
    for pair in (duty + speed, speed + duty):
        measured = interpret(translate(pair))
        assert float(row(measured, "Fan Device")[9]) == 0.196
        assert not any(line.startswith("Fan" + sep) for line in measured.splitlines())
    for raw, ratio in (("0%", 0), ("100 percent", 1), ("14.90 %", 0.149)):
        assert float(row(interpret(translate(percent("Fan 1", raw))), "Fan Device")[9]) == ratio
    for invalid in ("Disabled", "No Reading", "-1 percent", "100.1 percent"):
        assert not translate(percent("Fan 1", invalid))
    assert not translate(sensor("SEL usage", chassis, "Sensor Reading : 75 percent"))
    for name, entity in (("Fans", fan), ("Power Supplies", psu)):
        group = interpret(translate(sensor(name, entity, "States Asserted : [Fully Redundant]")))
        assert row(group, "Redundancy")[6] == "ok|"
        assert not any(x.startswith(("Fan Device" + sep, "Power Supply" + sep)) for x in group.splitlines())

    def bay(serial):
        return sep.join(["Disk Drive Bay", "1", "Bay 1", "", "", serial, "ok|", "", "Monitored by sensors: Drive 0"]) + "\n"

    disk = sep.join(["disk", "AB1", "Vendor", "Model", "2048", ""]) + "\n"
    for inventory, size in ((disk, "1048576"), (disk + disk, ""), ("", "")):
        result = row(awk("merge_inventory", inventory + bay("AB1")), "Disk Drive Bay")
        assert result[9] == size and result[6] == "ok|"
    assert row(awk("merge_inventory", disk + bay("AB2")), "Disk Drive Bay")[9] == ""
    # A bay with no FRU serial must keep its unique location when it reports a fault.
    location = "C3 P1I Bay 1"
    drive = sep.join(["disk", "AB1", "Vendor", "Model", "2048", location]) + "\n"
    entity = "26.1 (Disk or Disk Bay)"

    def located_bay(records, inventory=drive):
        return row(awk("merge_inventory", inventory + interpret(translate(records))), "Disk or Disk Bay")

    present = sensor(location, entity, "States Asserted : [Drive Present]")
    assert located_bay(present)[9] == "1048576"
    for first, second in (("Drive Present", "Drive Fault"), ("Drive Fault", "Drive Present")):
        fault = sensor(location, entity, f"States Asserted : Drive Slot\n [{first}]\n [{second}]")
        result = located_bay(fault)
        assert result[3:6] == ["Vendor", "Model", "AB1"] and result[9] == "1048576"
        assert set(result[6].rstrip("|").split("|")) == {"ok", "failed"}
        assert "Faulty" in result[7] and result[8] == "Monitored by sensors: " + location

    # Distinct sensor locations or multiple matching disks must remain ambiguous.
    other = sensor("C3 P1I Bay 2", entity, "States Asserted : [Drive Fault]")
    ambiguous = located_bay(present + other)
    assert "failed|" in ambiguous[6] and "C3 P1I Bay 2" in ambiguous[8] and not ambiguous[9]
    assert not located_bay(present, drive + drive)[9]

    # Logical FRU id 0a maps to decimal 10. The Linux capacity must not replace it.
    entity = "26.1 (Disk Drive Bay)"
    sdr = sensor("Drive 0", entity, "States Asserted : [Drive Present]") + (
        "Device ID : Disk\nEntity ID : " + entity + "\nLogical FRU Device : 0ah\n"
    )
    fru = sep.join(["@DISK", "fru-10", "4000787030016"]) + "\n"
    translated = awk("translateIpmi", fru + awk("sdr_formatter", sdr, "\n"))
    assert row(awk("merge_inventory", interpret(translated)), "Disk Drive Bay")[9] == "4000787030016"

    def dcmi(text):
        return awk("dcmi_power", text, " ")

    assert dcmi("    Instantaneous power reading:   57 Watts\n    Average power reading: 58 Watts\n") == "57"
    assert dcmi("Instantaneous power reading: 0 Watts\r\n") == "0"
    assert not dcmi("Instantaneous power reading: 9 Watts\nPower reading state is: deactivated\n")
    assert not dcmi("Instantaneous power reading: N/A Watts\n")
    print("Discrete IPMI, fan, disk capacity and DCMI checks passed")


if __name__ == "__main__":
    directory = Path(__file__).resolve().parents[3] / "main/connector/hardware/ipmi/LinuxIpmiTool"
    names = ("sdr_formatter", "translateIpmi", "interpret_sensors", "merge_inventory", "dcmi_power")
    fixtures = Path(__file__).resolve().parent / "discrete"
    run_tests(
        {name: (directory / (name + ".awk")).read_text(encoding="utf-8") for name in names},
        {path.stem: path.read_text(encoding="utf-8") for path in fixtures.glob("*.txt")},
    )

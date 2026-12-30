"""Exercise the Linux sysfs fallback with a temporary device tree and /bin/sh."""
import os
from pathlib import Path
from subprocess import check_output
from tempfile import TemporaryDirectory


def run_tests(script, root):
    # Test the embedded script as shipped, without an extra production path option.
    program = script.replace("/sys/class/", '"$TEST_SYSFS"/class/')

    def collect(flags):
        output = check_output(
            ["/bin/sh", "-c", program, "sysfs_sensors.sh", flags],
            env={**os.environ, "TEST_SYSFS": str(root)}, text=True,
        )
        rows = [line.split("\t") for line in output.splitlines()]
        assert all(len(row) == 9 for row in rows)
        assert len({row[1] for row in rows}) == len(rows)
        return rows

    def write(path, value):
        path.write_text(str(value) + "\n", encoding="utf-8")

    hwmon = root / "class/hwmon"
    thermal = root / "class/thermal"
    hwmon.mkdir(parents=True)
    thermal.mkdir()
    assert collect("TFV") == []

    # Two identical chips. The first is identified via its device link,
    # the second via the parent of its canonical hwmon directory.
    parent = root / "devices/slot A"
    parent.mkdir(parents=True)
    first = hwmon / "hwmon0"
    first.mkdir()
    (first / "device").symlink_to(parent)
    second = root / "devices/slot B/hwmon/hwmon1"
    second.mkdir(parents=True)
    (hwmon / "hwmon1").symlink_to(second)
    for folder, rpm in ((first, 0), (second, 1200)):
        write(folder / "name", "controller")
        write(folder / "fan1_input", rpm)
        write(folder / "fan1_label", "Chassis")
        write(folder / "fan1_min", 300)
    fans = {r[4]: r[1] for r in collect("F")}
    assert set(fans) == {"0", "1200"}
    assert all("hwmon0" not in key and "hwmon1" not in key and " " not in key for key in fans.values())

    # Swap the class numbers and change a display label. Neither changes the IDs.
    (hwmon / "hwmon1").unlink()
    first = first.rename(hwmon / "hwmon1")
    second = second.rename(second.with_name("hwmon0"))
    (hwmon / "hwmon0").symlink_to(second)
    write(first / "fan1_label", "Rear\tfan")
    assert {r[4]: r[1] for r in collect("F")} == fans

    def first_fan():
        rows = collect("F")
        assert len(rows) == 2
        return next(r for r in rows if r[1] == fans["0"])

    for fault, enabled, value, expected in (
        (1, 1, 1000, ""), (0, 0, 1000, ""), (0, 1, "bad", ""),
        (0, 1, -3, ""), (0, 1, 0, "0"), (0, 1, 1100, "1100"),
    ):
        write(first / "fan1_fault", fault)
        write(first / "fan1_enable", enabled)
        write(first / "fan1_input", value)
        assert first_fan()[4:] == [expected, "300", "", "", ""]

    zone = thermal / "thermal_zone0"
    zone.mkdir()
    write(zone / "type", "package")
    write(zone / "temp", 35000)
    [temp] = collect("T")
    assert temp[4] == "35000" and "thermal_zone" not in temp[1]
    zone = zone.rename(thermal / "thermal_zone9")
    write(zone / "mode", "disabled")
    [disabled] = collect("T")
    assert disabled[1] == temp[1] and disabled[4] == ""

    write(first / "temp1_input", 42500)
    write(first / "temp1_crit", 95000)
    write(first / "in0_input", 0)
    write(first / "in0_max", 1300)
    measured = {r[0]: r for r in collect("TV")}
    assert measured["Temperature"][4:] == ["42500", "", "95000", "", ""]
    assert measured["Voltage"][4:] == ["0", "", "", "1300", ""]
    write(first / "temp1_fault", 1)
    write(first / "in0_enable", 0)
    rows = collect("TV")
    assert len(rows) == 2
    for row in rows:
        expected = measured[row[0]].copy()
        expected[4] = ""
        assert row == expected

    # No per-device identity and no way to distinguish the two driver instances.
    for index in (2, 3):
        folder = hwmon / f"hwmon{index}"
        folder.mkdir()
        write(folder / "name", "virtual")
        write(folder / "fan1_input", 1000)
    assert len(collect("F")) == 2
    assert collect("") == []


if __name__ == "__main__":
    directory = Path(__file__).resolve().parents[3] / "main/connector/hardware/ipmi/LinuxIpmiTool"
    with TemporaryDirectory() as temp_dir:
        run_tests((directory / "sysfs_sensors.sh").read_text(encoding="utf-8"), Path(temp_dir))
    print("Sysfs identity, availability and recovery checks passed")

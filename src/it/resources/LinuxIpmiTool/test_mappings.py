"""Exercise the connector's inline AWK with Python 3, PyYAML and a POSIX awk."""
from pathlib import Path
from subprocess import check_output

import yaml


HERE = Path(__file__).resolve().parent
CONNECTOR = HERE.parents[2] / "main/connector/hardware/ipmi/LinuxIpmiTool"
CONFIG = yaml.safe_load((CONNECTOR / "LinuxIpmiTool.yaml").read_text(encoding="utf-8"))
ENCLOSURE = CONFIG["monitors"]["enclosure"]["simple"]
SOURCES = ENCLOSURE["sources"]
SEP = "\034"


def awk(script, data="", fs=SEP, ofs=SEP, **variables):
    args = ["awk", "-F", fs, "-v", "OFS=" + ofs]
    for key, value in variables.items():
        args.extend(["-v", f"{key}={value}"])
    return check_output([*args, script], input=data, text=True)


def check_transports():
    tools = [tool["sources"]["linuxAccess"] for tool in CONFIG["tools"].values()]
    guards = [SOURCES["linuxTarget"], SOURCES["directAccess"], *tools]
    assert len(guards) == 5
    for guard in guards:
        assert "transport" not in guard.get("variables", {})
    for host, transport, expected in [
        ("linux", "commandLine", ["linux", "", "linux", "linux", "linux"]),
        ("oob", "ipmi", ["", "ipmi", "", "", ""]),
        ("linux", "ipmi", ["", "ipmi", "", "", ""]),
        ("oob", "commandLine", [""] * 5),
    ]:
        assert [awk(g["script"], hostType=host, transport=transport).strip() for g in guards] == expected


def check_energy():
    # Count calls instead of simulating the MetricsHub energy integrator.
    metrics = ENCLOSURE["mapping"]["metrics"]
    expr = metrics["hw.enclosure.energy"].lstrip("= ")
    assert expr.count("fakeCounter(") == 1
    script = 'function fakeCounter(w) { calls++; return w }\n{ watts = (' + expr + '); print calls+0, watts }'
    for dcmi, sdr, watts in [("0", "116", "0"), ("12.5", "116", "12.5"), ("", "116", "116"),
                             ("", "0", "0"), ("", "", "")]:
        output = awk(script, SEP * 6 + sdr + "\n", dcmiWatts=dcmi)
        assert output == str(int(watts != "")) + SEP + watts + "\n"


def check_disks():
    command = SOURCES["allFrus"]["commandLine"].replace('access="$1"', 'access="ssh"').replace("$$", "$")
    image = yaml.safe_load((HERE / "emulation/command/image.yaml").read_text(encoding="utf-8"))
    assert any(entry["command"] == command for entry in image["image"])
    # Substitute synthetic OS output. Never probe the machine running the test.
    script = command.split('awk -v access="ssh" \'', 1)[1].removesuffix("'")
    script = script.replace('"/proc/meminfo"', '"/dev/null"')
    script = script.replace('"lsblk -bdnro KNAME,TYPE,SIZE"', 'blockCommand')
    assert "lsblk" not in script and "/proc/" not in script
    formatter = (CONNECTOR / "frus_formatter.awk").read_text(encoding="utf-8")
    selector = CONFIG["monitors"]["os_disk"]["simple"]["sources"]["disks"]["computes"][0]["script"]
    records = "".join(f"FRU Device Description : Disk (ID {i})\nSize : 2 TB\n" for i in range(1, 5))
    block_device = "echo sda disk 6000000000000"
    for access, command, expected in [
        ("ssh", block_device, "sda" + SEP + "6000000000000\n"),
        ("ssh", "false", ""),
        ("local", block_device, ""),
    ]:
        for extra in ("", "FRU Device Description : SSD (ID 5)\nSize : Unknown\n"):
            output = awk(script, records + extra, fs=" ", ofs=" ", access=access, blockCommand=command)
            table = awk(formatter, output, fs=" ")
            frus = [line.split(SEP)[1:] for line in table.split("\n") if line.startswith("@DISK" + SEP)]
            assert sorted(frus) == [[f"fru-{i}", "2000000000000"] for i in range(1, 5)]
            assert awk(selector, table) == expected


def check_sensor_rows():
    script = SOURCES["sysfsSensors"]["computes"][0]["script"]
    for family, raw, expected in [("Fan", "0", "0"), ("Fan", "", ""), ("Voltage", "", ""),
                                  ("Voltage", "3300", "3300"), ("Temperature", "42500", "42.5"),
                                  ("Temperature", "", "")]:
        sample = f"{family}\tchannel\tlabel\tchip\t{raw}\t1000\t\t\t\n"
        row = awk(script, sample).rstrip("\n").split(SEP)
        assert row == [family, "channel", "label", "chip", expected,
                       "1" if family == "Temperature" else "1000", "", "", ""]


if __name__ == "__main__":
    check_transports()
    check_energy()
    check_disks()
    check_sensor_rows()
    print("Transport, energy source selection, RAID inventory and sensor mapping checks passed")

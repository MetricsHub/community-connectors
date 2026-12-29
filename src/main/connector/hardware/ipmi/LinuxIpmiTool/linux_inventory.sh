#!/bin/sh
# The connector passes only the missing inventory families: CPU, memory,
# enclosure and disk. A failed optional probe must not discard earlier data.
export LC_ALL=C
families=$1
read_field() {
    [ -r "$1" ] && IFS= read -r value < "$1" && printf '%s' "$value"
}

case "$families" in
    *C*)
        # The maximum across logical CPUs handles asymmetric cores in a socket.
        for cpu in /sys/devices/system/cpu/cpu[0-9]*; do
            package=$(read_field "$cpu/topology/physical_package_id")
            case "$package" in ''|*[!0-9]*) continue ;; esac
            khz=$(read_field "$cpu/cpufreq/cpuinfo_max_freq")
            printf 'core\t%s\t%s\n' "$package" "$khz"
        done
        awk -F '[[:space:]]*:[[:space:]]*' '
            function emit() {
                if (packageId ~ /^[0-9]+$/)
                    print "identity", packageId, vendor, model
                packageId = vendor = model = ""
            }
            BEGIN { OFS = "\t" }
            $1 == "physical id" { packageId = $2 }
            $1 == "vendor_id" { vendor = $2 }
            $1 == "model name" { model = $2 }
            /^$/ { emit() }
            END { emit() }
        ' /proc/cpuinfo 2>/dev/null
        ;;
esac
case "$families" in
    *E*)
        for key in sys_vendor product_name product_serial board_vendor board_name board_serial; do
            printf 'system\t%s\t%s\n' "$key" "$(read_field "/sys/class/dmi/id/$key")"
        done
        ;;
esac
case "$families" in
    *D*)
        for disk in /sys/block/*; do
            serial=$(read_field "$disk/device/serial")
            [ -n "$serial" ] || continue
            printf 'disk\t%s\t%s\t%s\t%s\n' "$serial" "$(read_field "$disk/device/vendor")" "$(read_field "$disk/device/model")" "$(read_field "$disk/size")"
        done
        ;;
esac
case "$families" in
    *C*|*M*)
        # DMI type 4 is Processor Information, type 17 is Memory Device.
        if records=$(${sudo::/usr/sbin/dmidecode} -t 4,17 2>/dev/null); then
            printf '%s\n' "$records" | awk -v families="$families" '
                BEGIN { OFS = "\t" }
                function emit() {
                    if (kind == "cpu" && families ~ /C/ && status ~ /^Populated/ && socket != "")
                        print kind, socket, vendor, model, serial, speed, cores, threads
                    if (kind == "dimm" && families ~ /M/ && slot != "" && size > 0)
                        print kind, slot, vendor, part, serial, size, memoryType
                    kind = socket = slot = vendor = model = serial = speed = ""
                    status = cores = threads = part = size = memoryType = ""
                }
                /^Handle / { emit() }
                /^Processor Information/ { kind = "cpu" }
                /^Memory Device$/ { kind = "dimm" }
                /^[ \t]+[^:]+:/ {
                    sub(/^[ \t]+/, "")
                    key = substr($0, 1, index($0, ":") - 1)
                    sub(/^[^:]+:[ \t]*/, "")
                    sub(/[ \t]+$/, "")
                    if (tolower($0) ~ /^(unknown|not specified|none|not provided|to be filled by o.e.m.|0+)$/) next
                    if (key == "Socket Designation") socket = $0
                    if (key == "Locator") slot = $0
                    if (key == "Status") status = $0
                    if (key == "Manufacturer") vendor = $0
                    if (key == "Serial Number") serial = $0
                    if (key == "Version") model = $0
                    if (key == "Part Number") part = $0
                    if (key == "Type") memoryType = $0
                    if (key == "Core Count" && $0 ~ /^[0-9]+$/) cores = $0
                    if (key == "Thread Count" && $0 ~ /^[0-9]+$/) threads = $0
                    if (key == "Max Speed" && $0 ~ /^[0-9]+ MHz$/) speed = $1 + 0
                    if (key == "Size" && $0 ~ /^[0-9]+ [MGT]B$/)
                        size = $1 * ($2 == "TB" ? 1048576 : ($2 == "GB" ? 1024 : 1))
                }
                END { emit() }
            '
        fi
        ;;
esac
exit 0

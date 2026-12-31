#!/bin/sh
# The first argument selects the missing sensor families (T, F, V).
export LC_ALL=C
families="$1"

read_value() {
    [ -r "$1" ] || return
    { IFS= read -r value || [ -n "$value" ]; } 2>/dev/null < "$1" && printf '%s' "$value"
}

# Prefer the firmware or physical device behind the class link. Some
# drivers attach their hwmon directory directly to the parent device.
device_path() {
    for node in "$1/device/of_node" "$1/device/firmware_node" "$1/of_node" "$1/firmware_node" "$1/device" "$1"; do
        if [ -d "$node" ] && CDPATH= cd -P "$node" 2>/dev/null; then
            pwd -P
            return
        fi
    done
}

# Keep the channel and its limits even if a reading is unavailable.
# Use a private delimiter until labels have been cleaned for TSV output.
emit_sensor() {
    printf '%s\034%s\034%s\034%s\034%s\034%s\034%s\034%s\034%s\034%s\034%s\n' \
        "$family" "$source" "$device" "$chip" "$channel" "$label" "$reading" "$1" "$2" "$3" "$4"
}

inventory() {
    have_temp=0
    source=hwmon
    for dir in /sys/class/hwmon/hwmon*; do
        [ -d "$dir" ] || continue
        chip=$(read_value "$dir/name")
        device=$(device_path "$dir")
        for input in "$dir"/*_input; do
            case "$families:${input##*/}" in
                *T*:temp[0-9]*_input) family=Temperature; have_temp=1 ;;
                *F*:fan[0-9]*_input) family=Fan ;;
                *V*:in[0-9]*_input) family=Voltage ;;
                *) continue ;;
            esac
            base=${input%_input}
            channel=${base##*/}
            label=$(read_value "${base}_label")
            reading=""
            if [ "$(read_value "${base}_fault")" != 1 ] && [ "$(read_value "${base}_enable")" != 0 ]; then
                reading=$(read_value "$input")
            fi
            case "$family" in
                Temperature) emit_sensor "$(read_value "${base}_max")" "$(read_value "${base}_crit")" ;;
                Fan) emit_sensor "$(read_value "${base}_min")" ;;
                Voltage) emit_sensor "$(read_value "${base}_min")" "$(read_value "${base}_lcrit")" \
                                     "$(read_value "${base}_max")" "$(read_value "${base}_crit")" ;;
            esac
        done
    done

    # Thermal zones often duplicate hwmon. Choose by inventory, not by reading.
    case "$families:$have_temp" in
        *T*:0)
            source=thermal
            family=Temperature
            channel=temp
            for dir in /sys/class/thermal/thermal_zone*; do
                [ -f "$dir/temp" ] || continue
                chip=$(read_value "$dir/type")
                device=$(device_path "$dir")
                label=$chip
                reading=""
                if [ "$(read_value "$dir/mode")" != disabled ]; then
                    reading=$(read_value "$dir/temp")
                fi
                emit_sensor
            done ;;
    esac
}

inventory | awk '
    BEGIN { FS = "\034"; OFS = "\t" }
    # Mapping keys lose whitespace in the engine. Escape it and the separator.
    function component(s) {
        gsub(/%/, "%25", s)
        gsub(/:/, "%3A", s)
        gsub(/[[:space:]]/, "%20", s)
        return s
    }
    NF == 11 {
        device = $3
        sub(/\/(hwmon\/)?hwmon[0-9]+$/, "", device)
        sub(/\/thermal_zone[0-9]+$/, "", device)
        sub(/\/nvme\/nvme[0-9]+$/, "", device)
        sub(/^\/sys\/devices\//, "", device)
        chip = $4
        label = $6 == "" ? $5 : $6
        gsub(/[[:cntrl:]]/, " ", label)
        gsub(/[[:cntrl:]]/, " ", chip)
        id = "sysfs:" $2 ":" component(device) ":" component(chip) ":" $5
        reading = $7
        if (reading !~ /^-?[0-9]+$/ || ($1 == "Fan" && reading < 0) ||
            ($1 == "Temperature" && (reading < -273150 || reading >= 1000000))) reading = ""
        for (i = 8; i <= 11; i++) if ($i !~ /^-?[0-9]+$/) $i = ""
        keys[++n] = id
        count[id]++
        row[id] = $1 OFS id OFS label OFS (chip == "" ? $2 : chip) OFS reading OFS $8 OFS $9 OFS $10 OFS $11
    }
    END {
        # Never assign an arbitrary ordinal when two devices lack a unique identity.
        for (i = 1; i <= n; i++) if (count[keys[i]] == 1) print row[keys[i]]
    }
'

#!/bin/sh
# The first argument selects the missing sensor families (T, F, V).
families="$1"
read_value() {
    [ -r "$1" ] && IFS= read -r value < "$1" && printf '%s' "$value"
}

emit_sensor() {
    reading=$(read_value "$input")
    case "$reading" in
        ''|-|*[!0-9-]*) return ;;
    esac
    [ "$reading" -ge -273150 ] 2>/dev/null || return
    if [ "$family" = Fan ] && [ "$reading" -lt 0 ]; then return; fi
    if [ "$family" = Temperature ]; then
        [ "$reading" -lt 1000000 ] || return
        have_temp=1
    fi
    if [ "$input" = "$base/temp" ]; then
        label=$(read_value "$base/type")
    else
        label=$(read_value "${base}_label")
    fi
    [ -n "$label" ] || label=${base##*/}
    printf '%s\t%s\t%s\t%s\t%s' "$family" "$base" "$label" "$chip" "$reading"
    case "$family" in
        Temperature) printf '\t%s\t%s\n' "$(read_value "${base}_max")" "$(read_value "${base}_crit")" ;;
        Fan) printf '\t%s\n' "$(read_value "${base}_min")" ;;
        Voltage) printf '\t%s\t%s\t%s\t%s\n' "$(read_value "${base}_min")" "$(read_value "${base}_lcrit")" "$(read_value "${base}_max")" "$(read_value "${base}_crit")" ;;
    esac
}

have_temp=0
for dir in /sys/class/hwmon/hwmon*; do
    [ -d "$dir" ] || continue
    chip=$(read_value "$dir/name")
    [ -n "$chip" ] || chip=${dir##*/}
    for input in "$dir"/*_input; do
        case "$families:${input##*/}" in
            *T*:temp[0-9]*_input) family=Temperature ;;
            *F*:fan[0-9]*_input) family=Fan ;;
            *V*:in[0-9]*_input) family=Voltage ;;
            *) continue ;;
        esac
        base=${input%_input}
        [ "$(read_value "${base}_fault")" != 1 ] || continue
        [ "$(read_value "${base}_enable")" != 0 ] || continue
        emit_sensor
    done
done

# Thermal zones often duplicate hwmon temperatures.
case "$families:$have_temp" in
    *T*:0)
        for base in /sys/class/thermal/thermal_zone*; do
            family=Temperature
            chip=${base##*/}
            input="$base/temp"
            emit_sensor
        done ;;
esac
exit 0

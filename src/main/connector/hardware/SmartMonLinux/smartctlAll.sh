#!/bin/sh

# Collector only: discover SMART-capable devices, run smartctl -a,
# and emit a deterministic record stream for MetricsHub/Jawk.
# Output contract:
#   ###DEVICE;;<id>;;<smartctl_extra>;;<device>
#   <verbatim smartctl -a output>
#   ###ENDDEVICE

SMARTD=$1
SMARTCTL=$2
SEEN=

normalize_type() {
    case "$1" in
        SAT|sat)
            printf '%s' 'sat'
            ;;
        NVME|nvme)
            printf '%s' 'nvme'
            ;;
        SCSI|scsi)
            printf '%s' 'scsi'
            ;;
        ATA|ata)
            printf '%s' 'ata'
            ;;
        megaraid|MEGARAID)
            printf '%s' 'megaraid'
            ;;
        'USB NVMe '*)
            # [USB NVMe Realtek] -> sntrealtek
            printf 'snt%s' "${1#USB NVMe }" | tr 'A-Z' 'a-z'
            ;;
        'USB '*)
            # [USB JMicron] -> usbjmicron
            printf 'usb%s' "${1#USB }" | tr 'A-Z' 'a-z'
            ;;
        *)
            printf '%s' "$1"
            ;;
    esac
}

set -- $SMARTD
"$@" -q onecheck 2>&1 |
while IFS= read -r line; do
    case "$line" in
        "Device: "*' is SMART capable'*)
            set -- $line
            DISKID=$2
            DISKID=${DISKID%,}
            ID=$DISKID

            LABEL=
            EXTRA=
            KEY=

            case "$line" in
                *'['*']'*)
                    LABEL=${line#*[}
                    LABEL=${LABEL%%]*}
                    ;;
            esac
            case "$line" in
                *'['*_disk[_#]*']'*)
                    # The number of the disk is sometimes in the second label: [SAT] [jmb39x_disk_1]
                    LABEL=${line%%_disk[_#]*}
                    LABEL=${LABEL##*[}${line#"$LABEL"}
                    LABEL=${LABEL%%]*}
                    ;;
                *'[ASM1352R_'*)
                    LABEL=usbasm1352r_disk_${LABEL#*_}
                    ;;
            esac

            case "$DISKID" in
                /dev/bus/*)
                    continue
                    ;;
            esac
            # The label of a JMicron RAID does not give its variant, and smartctl would write to its volume to read a disk
            case "$LABEL" in
                jmb39x_disk_*)
                    continue
                    ;;
            esac

            if [ -n "$LABEL" ]; then
                # smartctl label encodes transport and optional slot/index.
                case "$LABEL" in
                    *_disk[_#]*)
                        # megaraid_disk_00 -> megaraid,00     aacraid_disk_00_01_2 -> aacraid,00,01,2
                        # hpt_disk_1/2/3 -> hpt,1/2/3         areca_disk#01_enc#02 -> areca,01/02
                        DEVTYPE=${LABEL%%_*}
                        DRIVENUM=$(printf '%s\n' "${LABEL#*_disk?}" | sed 's|_enc#|/|; s|_|,|g')
                        DEVTYPE=$(normalize_type "$DEVTYPE")
                        EXTRA="-d ${DEVTYPE},${DRIVENUM}"
                        KEY="$DISKID|$EXTRA"
                        # The disks behind a controller share its device: the option tells them apart
                        ID="$DISKID ${DEVTYPE},${DRIVENUM}"
                        ;;
                    *)
                        DEVTYPE=$(normalize_type "$LABEL")
                        EXTRA="-d ${DEVTYPE}"
                        KEY="$DISKID|$EXTRA"
                        ;;
                esac
            else
                KEY="$DISKID|plain"
            fi

            case "|$SEEN|" in
                *"|$KEY|"*)
                    # Skip duplicate device/type combinations.
                    continue
                    ;;
            esac
            SEEN="$SEEN|$KEY"

            set -- $SMARTCTL
            if [ -n "$EXTRA" ]; then
                set -- "$@" $EXTRA
            fi

            printf '###DEVICE;;%s;;%s;;%s\n' "$ID" "$EXTRA" "$DISKID"
            "$@" -a "$DISKID" 2>&1
            printf '%s\n' '###ENDDEVICE'
            ;;
    esac
done

#!/bin/sh

# smartd names an NVMe disk after its controller (/dev/nvme0), which cannot be read: read its first namespace.
DISK=$1

# A disk behind a controller ("-d megaraid,00"): the device is the controller or one of its volumes, not the disk
case "$3" in
    *,*)
        printf '%s\n' "MSHW;UNKNOWN;Unknown Status"
        exit 0
        ;;
esac
case "$DISK" in
    /dev/nvme*n[0-9]*) ;;
    /dev/nvme*) DISK=${DISK}n1 ;;
esac

# Read a few blocks from the target device/file to validate accessibility.
# ${sudo::/bin/dd} becomes "sudo /bin/dd" when sudo is enabled for dd, "/bin/dd" otherwise.
# LC_ALL=C: the messages below are in English.
# We discard the data itself and keep only stderr/stdout for status analysis.
ERRORMESSAGE=`LC_ALL=C ${sudo::/bin/dd} if=$DISK of=/dev/null count=20 2>&1`

# dd exited successfully: report a healthy status.
if [ "$?" = "0" ]; then
  printf '%s\n' "MSHW;OK;Working"
else
    # Keep only the part after the last colon to remove the noisy dd prefix.
    # Example:
    #   dd: failed to open '/dev/sdb': Permission denied
    # becomes:
    #   Permission denied
    ERRORMESSAGE=${ERRORMESSAGE##*:}
    ERRORMESSAGE=${ERRORMESSAGE# }

    case "$ERRORMESSAGE" in
        # Permission / missing-device cases are treated as UNKNOWN rather than ALARM.
        *denied*|*[Nn]o\ such\ file*|'')
            printf '%s\n' "MSHW;UNKNOWN;Unknown Status"
            ;;
        # Any other explicit dd error is reported as ALARM with the extracted message.
        *)
            printf '%s\n' "MSHW;ALARM;$ERRORMESSAGE"
            ;;
    esac
fi

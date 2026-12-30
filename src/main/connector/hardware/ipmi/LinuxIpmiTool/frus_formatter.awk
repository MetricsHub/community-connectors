BEGIN {
    fru = "FRU"
    # Table output splits printf text on OFS: SUBSEP, which no cell contains, keeps a ";" in its cell
    OFS = SUBSEP
}

function ltrim(ltrimString) {
    sub(/^[ \t\r\n]+/, "", ltrimString);
    return ltrimString
}
function rtrim(rtrimString) {
    sub(/[ \t\r\n]+$/, "", rtrimString);
    return rtrimString
}
function trim(trimString) {
    return rtrim(ltrim(trimString));
}

# One row, a cell per OFS-separated item (variable count, hence printf)
function printRow(row) {
    printf "%s\n", row
}

# @DISK identifies a physical FRU. Only @OSDISK identifies a Linux block device.
$1 == "@RAM" { print $1, $2; next }
$1 == "@DISK" || $1 == "@OSDISK" { print $1, $2, $3; next }

/FRU Device Description/ {
    if (fru != "FRU") {
        printRow(fru)
        fru = "FRU"
    }
}

{
    line = trim($0)
    fru = fru OFS line
}

END {
    printRow(fru)
}
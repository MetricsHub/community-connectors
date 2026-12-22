# The columns before the fan depend on the ROCm version, the last ones do not: Fan, Perf, PwrCap, VRAM%, GPU%
$1 ~ /^[0-9]+$/ && $(NF - 4) ~ /%$/ {
    fan = $(NF - 4)
    vram = $(NF - 1)
    sub(/%$/, "", fan)
    # N/A or Unsupported when the card does not report it
    if (!sub(/%$/, "", vram)) vram = ""
    print "card" $1, $1, fan, vram
}

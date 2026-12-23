# The columns before the fan depend on the ROCm version, the last ones do not: Fan, Perf, PwrCap, VRAM%, GPU%
# A GPU row starts with the device number, the row of its name is indented
/^[0-9]+[ \t]/ && NF >= 10 {
    fan = $(NF - 4)
    vram = $(NF - 1)
    # N/A or Unsupported when the card does not report it: keep the GPU, without the value
    if (!sub(/%$/, "", fan)) fan = ""
    if (!sub(/%$/, "", vram)) vram = ""
    print "card" $1, $1, fan, vram
}

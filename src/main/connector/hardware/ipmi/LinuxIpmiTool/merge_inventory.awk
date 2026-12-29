# Linux inventory precedes IPMI rows. Never use row order to pair sockets.
function key(s) {
    s = tolower(s)
    gsub(/[ _-]/, "", s)
    return s
}
function fill(original, extra) {
    return original == "" || tolower(original) == "unknown" ? extra : original
}
function note(original, extra) {
    if (extra == "") return original
    return original == "" ? extra : original " - " extra
}
function positive(value) {
    return value ~ /^[0-9]+([.][0-9]+)?$/ && value + 0 > 0
}
$1 == "core" || $1 == "identity" {
    if (!($2 in packages)) {
        packages[$2] = 1
        onlyPackage = $2
        packageCount++
    }
    if ($1 == "core" && positive($3) && $3 / 1000 > mhz[$2]) mhz[$2] = $3 / 1000
    if ($1 == "identity") {
        cpuVendor[$2] = $3
        cpuModel[$2] = $4
    }
    next
}
$1 == "system" {
    if (tolower($3) !~ /^(unknown|none|not specified|to be filled by o.e.m.)$/) systemInfo[$2] = $3
    next
}
$1 == "disk" {
    diskCount[$2]++
    diskVendor[$2] = $3
    diskModel[$2] = $4
    if (positive($5)) diskBytes[$2] = sprintf("%.0f", $5 * 512)
    next
}
$1 == "cpu" || $1 == "dimm" {
    slot = $1 ":" key($2)
    if ($1 == "cpu") {
        cpuCount++
        onlyCpu = slot
        cpuSlots[slot] = 1
        if (positive($6)) maxSpeed[slot] = $6
        if ($7 != "") details[slot] = $7 " cores"
        if ($8 != "") details[slot] = note(details[slot], $8 " threads")
    } else {
        dimms[slot] = 1
        mib[slot] = $6
        memoryType[slot] = $7
    }
    slotCount[slot]++
    label[slot] = $2
    vendor[slot] = $3
    model[slot] = $4
    serial[slot] = $5
    if ($5 != "") {
        serialCount[$1,$5]++
        serialSlot[$1,$5] = slot
    }
    next
}
function matchSlot(kind, name, sn,    slot) {
    if (sn != "" && serialCount[kind,sn] == 1) slot = serialSlot[kind,sn]
    else slot = kind ":" key(name)
    if (slotCount[slot] != 1) return ""
    if (sn != "" && serial[slot] != "" && sn != serial[slot]) return ""
    return slot
}
function sharedSpeed(    p, speed) {
    for (p in packages) {
        if (!positive(mhz[p])) return ""
        if (speed != "" && speed != mhz[p]) return ""
        speed = mhz[p]
    }
    return speed
}
$1 == "Processor" {
    if (!packageCount && !cpuCount) { print; next }
    seenCpu++
    # Store until END so that zero- and one-based entity numbering are distinct.
    id[seenCpu] = $2
    name[seenCpu] = $3
    maker[seenCpu] = $4
    product[seenCpu] = $5
    sn[seenCpu] = $6
    state[seenCpu] = $7
    message[seenCpu] = $8
    info[seenCpu] = $9
    speed[seenCpu] = $12
    description[seenCpu] = $13
    next
}
$1 == "Memory module" || $1 == "Memory Module" || $1 == "Memory Device" {
    seenMemory++
    slot = matchSlot("dimm", $3, $6)
    if (slot != "") {
        $4 = fill($4, vendor[slot])
        $5 = fill($5, model[slot])
        $6 = fill($6, serial[slot])
        if (!positive($10) && $5 !~ /[|][1-9][0-9]*$/) $10 = mib[slot]
        $11 = fill($11, memoryType[slot])
    }
    print
    next
}
$1 == "Enclosure" && length(systemInfo) {
    $2 = fill($2, systemInfo["sys_vendor"])
    $3 = fill($3, systemInfo["product_name"])
    $4 = fill($4, systemInfo["product_serial"])
    if (systemInfo["board_name"] != "")
        $8 = note($8, "Board: " systemInfo["board_vendor"] " " systemInfo["board_name"] " " systemInfo["board_serial"])
    print
    next
}
tolower($1) ~ /^disk (or disk bay|drive bay)$/ && $6 != "" && diskCount[$6] == 1 {
    $4 = fill($4, diskVendor[$6])
    $5 = fill($5, diskModel[$6])
    $10 = diskBytes[$6]
}
{ print }

END {
    common = sharedSpeed()
    # With identical DMI limits the socket order is immaterial.
    for (slot in cpuSlots) {
        if (!positive(maxSpeed[slot]) || (dmiSpeed != "" && dmiSpeed != maxSpeed[slot])) mixed = 1
        dmiSpeed = maxSpeed[slot]
    }
    if (mixed) dmiSpeed = ""
    # Use package IDs only for a complete, unambiguous set of matching IDs.
    aligned = seenCpu == packageCount
    for (i = 1; i <= seenCpu; i++)
        if (!(id[i] in packages) || used[id[i]]++) aligned = 0

    for (i = 1; i <= seenCpu; i++) {
        p = aligned ? id[i] : ""
        if (seenCpu == 1 && packageCount == 1) p = onlyPackage
        slot = matchSlot("cpu", name[i], sn[i])
        # A discrete IPMI sensor may carry the exact firmware socket label.
        if (slot == "" && info[i] ~ /^Monitored by sensors: [[:alnum:]_-]+$/) {
            sensor = info[i]
            sub(/^Monitored by sensors: /, "", sensor)
            slot = matchSlot("cpu", sensor, sn[i])
        }
        if (slot == "" && seenCpu == 1 && cpuCount == 1 && sn[i] == "") slot = onlyCpu
        value = speed[i]
        if (!positive(value)) value = (positive(mhz[p]) ? mhz[p] : common)
        if (!positive(value)) value = fill(maxSpeed[slot], dmiSpeed)
        print "Processor", id[i], name[i], fill(maker[i], fill(vendor[slot], cpuVendor[p])), fill(product[i], fill(model[slot], cpuModel[p])), fill(sn[i], serial[slot]), state[i], message[i], info[i], "", "", value, fill(description[i], details[slot])
    }
    if (!seenCpu && packageCount) {
        for (p in packages) {
            slot = (packageCount == 1 && cpuCount == 1 ? onlyCpu : "")
            value = positive(mhz[p]) ? mhz[p] : fill(maxSpeed[slot], dmiSpeed)
            print "Processor", "package-" p, "CPU " p, fill(cpuVendor[p], vendor[slot]), fill(cpuModel[p], model[slot]), serial[slot], "", "", "", "", "", value, details[slot]
        }
    } else if (!seenCpu) {
        for (slot in cpuSlots)
            if (slotCount[slot] == 1) print "Processor", slot, label[slot], vendor[slot], model[slot], serial[slot], "", "", "", "", "", maxSpeed[slot], details[slot]
    }
    if (!seenMemory) {
        for (slot in dimms)
            if (slotCount[slot] == 1) print "Memory module", slot, label[slot], vendor[slot], model[slot], serial[slot], "", "", "", mib[slot], memoryType[slot]
    }
}

# Reads the Xid lines of the kernel ring buffer (dmesg) and of the kernel journal (journalctl -k -o short-iso), where
# the same error may appear twice, and prints one row per GPU, code and message:
# device, xid, meaning, count, firstSeen, lastSeen, message
# The count is the larger of the two logs' counts: one of them may have lost older lines. The times come from the
# journal (dmesg prints seconds since the boot). Any other line (an error of dmesg or journalctl) is printed as is.
# Meanings and actions: NVIDIA's Xid catalog (docs.nvidia.com/deploy/xid-errors), for Ampere and later GPUs.
BEGIN {
	meaning[8] = "GPU stopped processing (idle timeout). Restart the application"
	meaning[13] = "Graphics engine exception, usually an application error. Restart the application, debug it with Compute Sanitizer"
	meaning[31] = "GPU memory page fault, usually an illegal memory access of the application. Restart the application, debug it with Compute Sanitizer"
	meaning[32] = "Invalid or corrupted push buffer stream, rarely the application (PCIe or hardware). Restart the application"
	meaning[38] = "Driver firmware error. Report it to NVIDIA if it recurs"
	meaning[43] = "GPU stopped processing a channel, usually an application error. The GPU stays healthy"
	meaning[44] = "Graphics engine fault during a context switch. Report it to NVIDIA if it recurs"
	meaning[45] = "Preemptive cleanup after a previous error or the end of an application. Look at the Xid logged before it"
	meaning[48] = "Double bit ECC error. Check the ECC counts (memoryHealth), contact support if it recurs"
	meaning[62] = "Internal micro-controller halt. Reset the GPU"
	meaning[63] = "GPU memory row remapping event. Reset the GPU when convenient to apply it"
	meaning[64] = "GPU memory row remapping failure. Reset the GPU, contact support"
	meaning[68] = "Video decoder (NVDEC) exception. Restart the application"
	meaning[69] = "Graphics engine class error. Restart the application, check it and its CUDA version"
	meaning[74] = "NVLink error. Check the links (topology), contact support if it recurs"
	meaning[79] = "GPU has fallen off the bus (PCIe link, power or hardware). Contact support"
	meaning[92] = "High single-bit ECC error rate. Contact support if it recurs"
	meaning[94] = "Contained memory error, the affected application was stopped. Restart it, reset the GPU when convenient"
	meaning[95] = "Uncontained memory error. Reset the GPU before restarting applications"
	meaning[109] = "Context switch timeout. Look at the Xid 154 that may follow"
	meaning[110] = "Security fault, uncommon unless the hardware fails. Reset the GPU"
	meaning[119] = "GSP firmware RPC timeout. Reset the GPU, contact support if it recurs"
	meaning[120] = "GSP firmware error. Reset the GPU"
	meaning[121] = "Corrected errors on the C2C link (Grace). Reset the GPU at the next service window"
	meaning[136] = "NVLink training failure. Reset the GPU"
	meaning[137] = "NVLink privilege error, usually an application error. Debug the application"
	meaning[140] = "Unrecovered ECC error. Reset the GPU, contact the vendor if it persists"
	meaning[154] = "The recovery action the driver recommends changed. Read it with memoryHealth"
}

/NVRM: Xid/ {
	message = substr($0, index($0, "NVRM: Xid"))
	if (!(message in seen)) {
		seen[message] = 1
		order[++count] = message
	}
	if ($0 ~ /^\[/) {
		fromDmesg[message]++
	} else {
		fromJournal[message]++
		if (!(message in first)) {
			first[message] = $1
		}
		last[message] = $1
	}
	next
}

{
	other[++otherCount] = $0
}

END {
	for (i = 1; i <= count; i++) {
		message = order[i]
		# NVRM: Xid (PCI:0000:8d:00): 79, pid=1234, name=python, GPU has fallen off the bus.
		device = message
		sub(/^NVRM: Xid \(PCI:/, "", device)
		sub(/\).*/, "", device)
		xid = message
		sub(/^NVRM: Xid \([^)]*\): */, "", xid)
		sub(/[^0-9].*/, "", xid)
		text = message
		sub(/^NVRM: Xid \([^)]*\): *[0-9]*,? */, "", text)
		times = fromDmesg[message] > fromJournal[message] ? fromDmesg[message] : fromJournal[message]
		print device, xid, (xid in meaning ? meaning[xid] : "See NVIDIA's Xid catalog"), times, first[message], last[message], text
	}
	for (i = 1; i <= otherCount; i++) {
		print "", "", "", "", "", "", other[i]
	}
	if (count == 0 && otherCount == 0) {
		print "", "", "", "", "", "", "No Xid error in the kernel log since the boot"
	}
}

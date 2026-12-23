# LC_ALL=C in the snapshot makes the df header independent of the host locale.
# Modern: Filesystem Mounted on Type Used Avail 1B-blocks
# Legacy: Filesystem Type 1024-blocks Used Available Capacity Mounted on
/^Filesystem[ \t]/ {
    legacy = ($2 == "Type")
    next
}

# Exclude pseudo and remote filesystems.
$1 ~ /\/dev/ {
	if (!legacy) {
		# Modern: df -B1 --output=source,target,fstype,used,avail,size
		# The mountpoint can contain spaces
		size = $NF
		free = $(NF - 1)
		used = $(NF - 2)
		fstype = $(NF - 3)
		mountpoint = $2
		for (i = 3; i <= NF - 4; i++) mountpoint = mountpoint " " $i
	} else {
		# Legacy: df -k -P -T
		size = $3 * 1024
		used = $4 * 1024
		free = $5 * 1024
		mountpoint = $7
		for (i = 8; i <= NF; i++) mountpoint = mountpoint " " $i
		fstype = $2
	}

	if (size <= 0) next

	# Read-only images, always 100% full (Snap packages)
	if (fstype == "squashfs") next

	reserved = size - (used + free)
	if (reserved < 0) reserved = 0

	# A device can be mounted at several mountpoints: the id is the pair, system.device the device alone
	print $1 "(" mountpoint ")", mountpoint, fstype, used, free, used / size, free / size, reserved, reserved / size, $1
}

# The disks of the Drive resources, then those of SimpleStorage that no Drive resource describes.
# In:  the disks: Source (drive or simple);<System>;Path;Name;Manufacturer;Model;SerialNumber;State;DriveName, or for simple
#      the Storage that the resource links to instead of DriveName
# Out: <System>;ID;Name;Manufacturer;Model;SerialNumber;Path of the Drive resource that answers, empty for simple
#
# path and described are kept from one discovery to the next (persistent: true): a request that fails must not give another
# ID to a disk. So is filled: a Storage that listed a drive once may answer empty for a while, and this must not bring its
# SimpleStorage devices back
NR == 1 {
	# The serial number that each URI gives now, to tell a disk that moved to another bay from a second URI
	for (i in drives) {
		absent[drives[i][2]] = (drives[i][7] == "Absent")
		holds[drives[i][2]] = (drives[i][7] == "Absent" ? "" : toupper(drives[i][6]))
	}
	for (key in path) {
		split(key, disk, SUBSEP)
		if ((path[key] in holds) && holds[path[key]] != disk[1]) {
			delete path[key]
			delete missed[key]
		}
	}
	for (key in described) {
		if (described[key] in holds) {
			delete described[key]
			delete unread[key]
		}
	}
	for (i in storageDriveLinks) {
		controller = storageDriveLinks[i][3]
		uri = storageDriveLinks[i][2]
		answered[controller] = 1
		if (uri != "" && !(uri in holds)) {
			# An empty slot or a drive: the next discovery tells
			uncertain[controller] = 1
		} else if (uri != "" && !absent[uri]) {
			filled[controller] = 1
		}
	}
}

{
	for (i = 1; i <= 9; i++) {
		if ($i == "NULL") {
			$i = ""
		}
	}
}

# The empty slots, and the row that an empty array gives
$8 == "Absent" || $4 == "" {
	next
}

$1 == "drive" {
	id = $3
	if ($6 != "" && $9 != "") {
		described[$2, $9, $6] = $3
	}
	# A drive may have one URI in its Storage and another in its chassis: the serial number tells, unless it is a placeholder.
	# Its first URI stays its ID. When this one does not answer, the disk is read in the other
	serial = toupper($7)
	if (length(serial) >= 4 && serial ~ /[1-9A-Z]/ && serial !~ /^(NONE|NULL|UNKNOWN|NOT |DEFAULT|TO BE FILLED)/) {
		key = serial SUBSEP $6
		if (!(key in path)) {
			path[key] = $3
		}
		id = path[key]
		if (id != $3 && (id in holds) || seen[key]++) {
			next
		}
	}
	print $2, id, $4, $5, $6, $7, $3
	next
}

# A SimpleStorage device is read in the Storage that its resource links to, unless this one answers without any drive
$9 != "" && (!($9 in answered) || ($9 in filled) || ($9 in uncertain)) {
	next
}

# ponytail: a SimpleStorage device has no serial number. When its resource does not link to a Storage (before v1.3), it is
# a known drive only if one of the same system has the same name and model: otherwise the disk is reported twice
!(($2, $4, $6) in described) {
	print $2, $3, $4, $5, $6, $7, ""
}

END {
	# What did not answer for 24 discoveries, a day by default, is gone: an outage is shorter
	for (key in path) {
		if (key in seen) {
			delete missed[key]
		} else if (++missed[key] > 24) {
			delete path[key]
			delete missed[key]
		}
	}
	for (key in described) {
		if (described[key] in holds) {
			delete unread[key]
		} else if (++unread[key] > 24) {
			delete described[key]
			delete unread[key]
		}
	}
	delete absent
	delete holds
	delete answered
	delete uncertain
	delete seen
}

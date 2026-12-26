# The disks of the Drive resources, then those of SimpleStorage that no Drive resource describes.
# In:  one disk per row, with the columns that BEGIN names
# Out: <System>;ID;Name;Manufacturer;Model;SerialNumber;Path of the Drive resource that answers, empty for simple
#
# path and described are kept from one discovery to the next (persistent: true): a request that fails must not give another
# ID to a disk. So is filled: a Storage that listed a drive once may answer empty for a while, and this must not bring its
# SimpleStorage devices back
BEGIN {
	SOURCE = 1 # drive or simple
	SYSTEM = 2
	PATH = 3
	NAME = 4
	MANUFACTURER = 5
	MODEL = 6
	SERIAL_NUMBER = 7
	STATE = 8
	DRIVE_NAME = 9 # Of a drive
	STORAGE = 9 # Of a simple: the Storage that its resource links to
	COLUMNS = 9
}

NR == 1 {
	# The serial number that each URI gives now, to tell a disk that moved to another bay from a second URI. The source drives
	# has the same columns, counted from 0
	for (i in drives) {
		uri = drives[i][PATH - 1]
		absent[uri] = (drives[i][STATE - 1] == "Absent")
		holds[uri] = (absent[uri] ? "" : toupper(drives[i][SERIAL_NUMBER - 1]))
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
	# JsonID;<System>;Path;<Storage>, counted from 0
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
	for (i = 1; i <= COLUMNS; i++) {
		if ($i == "NULL") {
			$i = ""
		}
	}
}

# The empty slots, and the row that an empty array gives
$STATE == "Absent" || $NAME == "" {
	next
}

$SOURCE == "drive" {
	id = $PATH
	if ($MODEL != "" && $DRIVE_NAME != "") {
		described[$SYSTEM, $DRIVE_NAME, $MODEL] = $PATH
	}
	# A drive may have one URI in its Storage and another in its chassis: the serial number tells, unless it is a placeholder.
	# Its first URI stays its ID. When this one does not answer, the disk is read in the other
	serial = toupper($SERIAL_NUMBER)
	if (length(serial) >= 4 && serial ~ /[1-9A-Z]/ && serial !~ /^(NONE|NULL|UNKNOWN|NOT |DEFAULT|TO BE FILLED)/) {
		key = serial SUBSEP $MODEL
		if (!(key in path)) {
			path[key] = $PATH
		}
		id = path[key]
		if (id != $PATH && (id in holds) || seen[key]++) {
			next
		}
	}
	print $SYSTEM, id, $NAME, $MANUFACTURER, $MODEL, $SERIAL_NUMBER, $PATH
	next
}

# A SimpleStorage device is read in the Storage that its resource links to, unless this one answers without any drive
$STORAGE != "" && (!($STORAGE in answered) || ($STORAGE in filled) || ($STORAGE in uncertain)) {
	next
}

# ponytail: a SimpleStorage device has no serial number. When its resource does not link to a Storage (before v1.3), it is
# a known drive only if one of the same system has the same name and model: otherwise the disk is reported twice
!(($SYSTEM, $NAME, $MODEL) in described) {
	print $SYSTEM, $PATH, $NAME, $MANUFACTURER, $MODEL, $SERIAL_NUMBER, ""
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

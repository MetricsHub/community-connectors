# The disks of the Drive resources, then those of SimpleStorage that no Drive resource describes.
# In:  the links to the drives (JsonID;<System>;Path), then the disks:
#      Source (drive or simple);<System>;Path;Name;Manufacturer;Model;SerialNumber;State;DriveName
# Out: <System>;Path;Name;Manufacturer;Model;SerialNumber
#
# path and described are kept from one discovery to the next (persistent: true): a request that fails once must not give
# another ID to a disk
NR == 1 {
	# The serial number that each URI gives now, to tell a disk that moved to another bay from a second URI
	for (i in drives) {
		holds[drives[i][2]] = (drives[i][7] == "Absent" ? "" : toupper(drives[i][6]))
	}
}

{
	for (i = 1; i <= 9; i++) {
		if ($i == "NULL") {
			$i = ""
		}
	}
}

$1 != "drive" && $1 != "simple" {
	linked[$3] = 1
	next
}

# The empty slots, and the row that an empty array gives
$8 == "Absent" || $4 == "" {
	next
}

$1 == "drive" {
	# A drive may have one URI in its Storage and another in its chassis: the serial number tells, unless it is a placeholder.
	# It keeps its first URI as long as something links to it, unless this one now gives another disk, or none
	serial = toupper($7)
	if (length(serial) >= 4 && serial ~ /[1-9A-Z]/ && serial !~ /^(NONE|NULL|UNKNOWN|NOT |DEFAULT|TO BE FILLED)/) {
		key = serial SUBSEP $6
		first = path[key]
		if (first != "" && first != $3 && (first in linked) && (!(first in holds) || holds[first] == serial)) {
			next
		}
		path[key] = $3
	}
	if ($6 != "" && $9 != "") {
		described[$2, $9, $6] = $3
	}
}

# ponytail: a SimpleStorage device has no serial number. When its resource does not link to a Storage (before v1.3), it is
# a known drive only if one of the same system has the same name and model: otherwise the disk is reported twice
$1 == "simple" && (($2, $4, $6) in described) {
	next
}

{
	print $2, $3, $4, $5, $6, $7
}

END {
	for (key in path) {
		if (!(path[key] in linked)) {
			delete path[key]
		}
	}
	for (key in described) {
		if (!(described[key] in linked)) {
			delete described[key]
		}
	}
	delete linked
	delete holds
}

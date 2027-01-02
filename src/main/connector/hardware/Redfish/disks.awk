# The disks of the Drive resources, then those of SimpleStorage that no Drive resource describes.
# In:  drives, the Drive resources: <System>;Path in "entry", the answer in "value"
#      storages, the Storage resources that answered, by path
#      simpleStorageCollections, the collections: the system in "entry", the answer in "value"
#      simpleStorages, the SimpleStorage resources that answered, by path
# Out: <System>;ID;Name;Manufacturer;Model;SerialNumber;Path of the Drive resource that answers, empty for SimpleStorage;State
#      An empty slot has a row too: without any row, the source would count as not answering
#
# path and described are kept from one discovery to the next (persistent: true): a request that fails must not give another
# ID to a disk. So is filled: a Storage that listed a drive once may answer empty for a while, and this must not bring its
# SimpleStorage devices back

function printDrive(drive, parent, uri,  id, serial, key) {
	if (drive["Status"]["State"] == "Absent") {
		print parent, uri, drive["Id"], "", "", "", "", "Absent"
		return
	}
	if (drive["Id"] == "") {
		return
	}
	id = uri
	if (drive["Model"] != "" && drive["Name"] != "") {
		described[parent, drive["Name"], drive["Model"]] = uri
	}
	# A drive may have one URI in its Storage and another in its chassis: the serial number tells, unless it is a placeholder.
	# Its first URI stays its ID. When this one does not answer, the disk is read in the other
	serial = toupper(drive["SerialNumber"])
	if (length(serial) >= 4 && serial ~ /[1-9A-Z]/ && serial !~ /^(NONE|NULL|UNKNOWN|NOT |DEFAULT|TO BE FILLED)/) {
		key = serial SUBSEP drive["Model"]
		if (!(key in path)) {
			path[key] = uri
		}
		id = path[key]
		if (id != uri && (id in holds) || seen[key]++) {
			return
		}
	}
	print parent, id, drive["Id"], drive["Manufacturer"], drive["Model"], drive["SerialNumber"], uri, ""
}

function printSimpleStorage(simpleStorage, parent, uri,  storage, i) {
	# The devices are read in the Storage that their resource links to, unless this one answers without any drive
	storage = simpleStorage["Links"]["Storage"]["@odata.id"]
	if (storage != "" && (!(storage in storages) || (storage in filled) || (storage in uncertain))) {
		return
	}
	for (i = 0; i < length(simpleStorage["Devices"]); i++) {
		printDevice(simpleStorage["Devices"][i], parent, uri)
	}
}

# ponytail: a SimpleStorage device has no serial number. When its resource does not link to a Storage (before v1.3), it is
# a known drive only if one of the same system has the same name and model: otherwise the disk is reported twice
function printDevice(device, parent, uri) {
	if (device["Status"]["State"] != "Absent" && device["Name"] != "" && !((parent, device["Name"], device["Model"]) in described)) {
		# A device has no ID of its own, only a name
		print parent, uri "#/Devices/" device["Name"], device["Name"], device["Manufacturer"], device["Model"], device["SerialNumber"], "", ""
	}
}

# A Storage that answered: does it have a drive?
function readStorage(storage, links,  i, uri) {
	for (i = 0; i < length(links); i++) {
		uri = links[i]["@odata.id"]
		if (uri != "" && !(uri in holds)) {
			# An empty slot or a drive: the next discovery tells
			uncertain[storage] = 1
		} else if (uri != "" && !absent[uri]) {
			filled[storage] = 1
		}
	}
}

BEGIN {
	# The serial number that each URI gives now, to tell a disk that moved to another bay from a second URI
	for (i = 0; i < length(drives); i++) {
		if ("value" in drives[i]) {
			uri = drives[i]["entry"][1]
			absent[uri] = (drives[i]["value"]["Status"]["State"] == "Absent")
			holds[uri] = (absent[uri] ? "" : toupper(drives[i]["value"]["SerialNumber"]))
		}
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
	for (storage in storages) {
		readStorage(storage, storages[storage]["Drives"])
	}

	for (i = 0; i < length(drives); i++) {
		if ("value" in drives[i]) {
			printDrive(drives[i]["value"], drives[i]["entry"][0], drives[i]["entry"][1])
		}
	}
	for (i = 0; i < length(simpleStorageCollections); i++) {
		for (j = 0; j < length(simpleStorageCollections[i]["value"]["Members"]); j++) {
			uri = simpleStorageCollections[i]["value"]["Members"][j]["@odata.id"]
			printSimpleStorage(simpleStorages[uri], simpleStorageCollections[i]["entry"]["@odata.id"], uri)
		}
	}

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
	delete uncertain
	delete seen
}

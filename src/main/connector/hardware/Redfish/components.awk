# The fans, temperatures and voltages of the chassis: those that Thermal and ThermalMetrics describe, then the members of
# the Fans and Sensors collections, sorted into the monitors they give.
# In:  input, the resources that resourceLinks.awk lists: Kind;<System>;Path in "entry", the answer in "value"
#      members, the members of the collections that answered, by path
# Out: one monitor per row, with the columns of its type:
#      fan;ID;<System>;Name;LowDegraded;LowCritical;MaxPercent;LowDegradedPercent;LowCriticalPercent
#      temperature;ID;<System>;Name;ReadingBasis;Reading;HighDegraded;HighCritical
#      voltage;ID;<System>;Name;LowDegraded;LowCritical;HighDegraded;HighCritical

function printThermalFan(fan, path, parent) {
	# Exclude only the empty slots
	if (fan["MemberId"] == "" || fan["Status"]["State"] == "Absent") {
		return
	}
	# ReadingUnits is RPM or Percent: the thresholds are then percentages of the maximum speed
	if (tolower(fan["ReadingUnits"]) == "percent") {
		print "fan", path "#/Fans/" fan["MemberId"], parent, fan["Name"], "", "", 100, fan["LowerThresholdNonCritical"], fan["LowerThresholdCritical"]
	} else {
		print "fan", path "#/Fans/" fan["MemberId"], parent, fan["Name"], fan["LowerThresholdNonCritical"], fan["LowerThresholdCritical"], fan["MaxReadingRange"], "", ""
	}
}

function printThermalTemperature(sensor, path, parent) {
	# Exclude only the empty slots: a sensor that is not Enabled (StandbyOffline while the host is off, ...) or has no valid
	# reading still exists, and keeps its monitor
	if (sensor["MemberId"] != "" && sensor["Status"]["State"] != "Absent") {
		print "temperature", path "#/Temperatures/" sensor["MemberId"], parent, sensor["Name"], "", sensor["ReadingCelsius"], sensor["UpperThresholdNonCritical"], sensor["UpperThresholdCritical"]
	}
}

# A reading of ThermalMetrics, unless it comes from a sensor of a Sensors collection
function printMetricsTemperature(metric, path, parent,  uri, name, sensors) {
	uri = metric["DataSourceUri"]
	name = metric["DeviceName"]
	for (sensors in sensorCollections) {
		if (index(uri, sensors "/") == 1) {
			return
		}
	}
	if (name != "" || uri != "") {
		print "temperature", path "#/TemperatureReadingsCelsius/" (uri != "" ? uri : name), parent, (name != "" ? name : uri), "", metric["Reading"], "", ""
	}
}

function printResource(resource, path, parent,  i) {
	for (i = 0; i < length(resource["Fans"]); i++) {
		printThermalFan(resource["Fans"][i], path, parent)
	}
	for (i = 0; i < length(resource["Temperatures"]); i++) {
		printThermalTemperature(resource["Temperatures"][i], path, parent)
	}
	for (i = 0; i < length(resource["TemperatureReadingsCelsius"]); i++) {
		printMetricsTemperature(resource["TemperatureReadingsCelsius"][i], path, parent)
	}
}

function chassisOf(path) {
	sub(/\/(ThermalSubsystem|Sensors)\/.*/, "", path)
	return path
}

# Without the answer of a fan, or of the Fans collection, its tachometers are unknown: they would become fans until the next
# discovery. failed is kept from one discovery to the next (persistent: true): after a second failure in a row, the
# tachometers of the chassis are reported anyway
function checkFanAnswer(path, answered) {
	if (answered) {
		delete failed[path]
	} else if (!failed[path]++) {
		incomplete[chassisOf(path)] = 1
	}
}

# The sensors of the speed of a fan: the fan itself reports it, and an empty slot has none
function readFanSensors(fan,  second) {
	ofFan[fan["SpeedPercent"]["DataSourceUri"]] = 1
	second = fan["SecondarySpeedPercent"]["DataSourceUri"]
	# The second rotor is a fan of its own: the fan does not report its status
	if (fan["Status"]["State"] == "Absent") {
		ofFan[second] = 1
	} else {
		rotor[second] = 1
	}
}

# Lists the members of a collection, except the empty slots, and what two chassis share
function listMembers(links, kind, parent,  i, path) {
	for (i = 0; i < length(links); i++) {
		path = links[i]["@odata.id"]
		if (kind == "fans" && path != "") {
			checkFanAnswer(path, (path in members))
		}
		if (!(path in members)) {
			continue
		}
		if (kind == "fans") {
			readFanSensors(members[path])
		}
		if (members[path]["Status"]["State"] != "Absent" && !(path in kindOf)) {
			paths[++count] = path
			kindOf[path] = kind
			systemOf[path] = parent
		}
	}
}

function isPercent(sensor) {
	return sensor["ReadingType"] == "Percent" || sensor["ReadingUnits"] == "%"
}

# ReadingType and SpeedRPM are optional. OpenBMC reports a tachometer in percent, with its speed in SpeedRPM: null while the
# host is off
function isTachometer(sensor) {
	return sensor["ReadingType"] == "Percent" && ("SpeedRPM" in sensor) || sensor["SpeedRPM"] != "" || sensor["ReadingType"] == "Rotational" || sensor["ReadingUnits"] == "RPM"
}

# Prints a fan with the thresholds of a sensor, if this one is listed, in percent or in RPM. OpenBMC keeps the thresholds in
# RPM for a reading in percent: above 100, they are no percentage
function printFan(path, name, sensor, max,  degraded, critical) {
	if (sensor in kindOf) {
		degraded = members[sensor]["Thresholds"]["LowerCaution"]["Reading"]
		critical = members[sensor]["Thresholds"]["LowerCritical"]["Reading"]
		if (isPercent(members[sensor]) && degraded + 0 <= 100 && critical + 0 <= 100) {
			print "fan", path, systemOf[path], name, "", "", max, degraded, critical
			return
		}
	}
	print "fan", path, systemOf[path], name, degraded, critical, max, "", ""
}

function printMember(member, path, kind,  type, units) {
	type = member["ReadingType"]
	units = member["ReadingUnits"]
	if (kind == "fans") {
		printFan(path, member["Name"], member["SpeedPercent"]["DataSourceUri"], member["SpeedPercent"]["Reading"] member["SpeedPercent"]["DataSourceUri"] != "" ? 100 : "")
	} else if (isTachometer(member) || (path in rotor)) {
		# A tachometer that no fan refers to
		if (kind != "powerSensors" && !(path in ofFan) && !(chassisOf(path) in incomplete)) {
			printFan(path, member["Name"], path, isPercent(member) ? 100 : "")
		}
	} else if (units == "Cel" || (type == "Temperature" && units == "")) {
		if (kind != "powerSensors") {
			print "temperature", path, systemOf[path], member["Name"], member["ReadingBasis"], member["Reading"], member["Thresholds"]["UpperCaution"]["Reading"], member["Thresholds"]["UpperCritical"]["Reading"]
		}
	} else if (units == "V" || (type == "Voltage" && units == "")) {
		if (kind != "thermalSensors") {
			print "voltage", path, systemOf[path], member["Name"], member["Thresholds"]["LowerCaution"]["Reading"], member["Thresholds"]["LowerCritical"]["Reading"], member["Thresholds"]["UpperCaution"]["Reading"], member["Thresholds"]["UpperCritical"]["Reading"]
		}
	}
}

BEGIN {
	for (i = 0; i < length(input); i++) {
		kind = input[i]["entry"][0]
		path = input[i]["entry"][2]
		if (kind == "fans") {
			checkFanAnswer(path, ("value" in input[i]))
		} else if (kind ~ /ensors$/) {
			sub(/\/+$/, "", path)
			sensorCollections[path] = 1
		}
		listMembers(input[i]["value"]["Members"], kind, input[i]["entry"][1])
	}
	for (i = 0; i < length(input); i++) {
		printResource(input[i]["value"], input[i]["entry"][2], input[i]["entry"][1])
	}
	for (i = 1; i <= count; i++) {
		printMember(members[paths[i]], paths[i], kindOf[paths[i]])
	}
	# Only failed is kept
	count = 0
	delete sensorCollections
	delete paths
	delete kindOf
	delete systemOf
	delete ofFan
	delete rotor
	delete incomplete
}

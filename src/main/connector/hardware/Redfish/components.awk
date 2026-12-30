# Sorts the members of the Fans and Sensors collections into the monitors they give.
# In:  one member per row, with the columns that BEGIN names
# Out: one monitor per row, with the columns of its type:
#      fan;Path;<System>;Name;LowDegraded;LowCritical;MaxPercent;LowDegradedPercent;LowCriticalPercent
#      temperature;Path;<System>;Name;HighDegraded;HighCritical;ReadingBasis;Reading
#      voltage;Path;<System>;Name;LowDegraded;LowCritical;HighDegraded;HighCritical
BEGIN {
	KIND = 2 # Collection of the member, from resourceLinks.awk: fans, sensors, thermalSensors or powerSensors
	SYSTEM = 3
	PATH = 4
	NAME = 5
	STATE = 6
	# Of a sensor
	READING_TYPE = 7
	READING_UNITS = 8
	SPEED_RPM = 9
	LOWER_CAUTION = 10
	LOWER_CRITICAL = 11
	UPPER_CAUTION = 12
	UPPER_CRITICAL = 13
	# Of a fan: its speed, and the paths of the sensors of its first and second rotors
	SPEED_PERCENT = 14
	SPEED_SENSOR = 15
	SECOND_SENSOR = 16
	# Of a sensor
	READING_BASIS = 17
	READING = 18
	COLUMNS = 18
}

{
	# OpenBMC reports a tachometer in percent, with its speed in SpeedRPM: null while the host is off
	percentTachometer = ($READING_TYPE == "Percent" && $SPEED_RPM != "")
	for (i = 1; i <= COLUMNS; i++) {
		if ($i == "NULL") {
			$i = ""
		}
	}
}

# The sensors of the speed of a fan: the fan itself reports it, and an empty slot has none
$KIND == "fans" {
	answered[$PATH] = 1
	if ($SPEED_SENSOR != "") {
		ofFan[$SPEED_SENSOR] = 1
	}
	# The second rotor is a fan of its own: the fan does not report its status
	if ($SECOND_SENSOR != "") {
		if ($STATE == "Absent") {
			ofFan[$SECOND_SENSOR] = 1
		} else {
			rotor[$SECOND_SENSOR] = 1
		}
	}
}

# Exclude only the empty slots, and what two chassis share
$STATE == "Absent" || $PATH == "" || ($PATH in seen) {
	next
}

{
	seen[$PATH] = 1
	count++
	for (i = 1; i <= COLUMNS; i++) {
		cell[count, i] = $i
	}
	row[$PATH] = count
	percent[count] = ($READING_TYPE == "Percent" || $READING_UNITS == "%")
	tachometer[count] = percentTachometer
}

function chassis(path) {
	sub(/\/(ThermalSubsystem|Sensors)\/.*/, "", path)
	return path
}

# Prints the fan of row r with the thresholds of the sensor of row s (none when s is empty), in percent or in RPM. OpenBMC
# keeps the thresholds in RPM for a reading in percent: above 100, they are no percentage
function printFan(r, s, hasPercent,  degraded, critical, max) {
	degraded = s ? cell[s, LOWER_CAUTION] : ""
	critical = s ? cell[s, LOWER_CRITICAL] : ""
	max = hasPercent ? 100 : ""
	if (s && percent[s] && degraded + 0 <= 100 && critical + 0 <= 100) {
		print "fan", cell[r, PATH], cell[r, SYSTEM], cell[r, NAME], "", "", max, degraded, critical
	} else {
		print "fan", cell[r, PATH], cell[r, SYSTEM], cell[r, NAME], degraded, critical, max, "", ""
	}
}

END {
	# Without the answer of a fan, or of the Fans collection, its tachometers are unknown: they would become fans until the
	# next discovery. failed is kept from one discovery to the next (persistent: true): after a second failure in a row, the
	# tachometers of the chassis are reported anyway
	for (i in resourceLinks) {
		if (resourceLinks[i][0] == "fans") {
			asked[resourceLinks[i][2]] = 1
			if (index(resources, "\"" resourceLinks[i][2] "\"")) {
				answered[resourceLinks[i][2]] = 1
			}
		}
	}
	for (i in memberLinks) {
		if (memberLinks[i][1] == "fans") {
			asked[memberLinks[i][3]] = 1
		}
	}
	for (path in asked) {
		if (path in answered) {
			delete failed[path]
		} else if (!failed[path]++) {
			incomplete[chassis(path)] = 1
		}
	}
	for (r = 1; r <= count; r++) {
		kind = cell[r, KIND]
		path = cell[r, PATH]
		type = cell[r, READING_TYPE]
		units = cell[r, READING_UNITS]
		if (kind == "fans") {
			printFan(r, row[cell[r, SPEED_SENSOR]], cell[r, SPEED_PERCENT] != "" || cell[r, SPEED_SENSOR] != "")
		} else if (type == "Rotational" || units == "RPM" || cell[r, SPEED_RPM] != "" || tachometer[r] || (path in rotor)) {
			# A tachometer that no fan refers to. ReadingType and SpeedRPM are optional
			if (kind != "powerSensors" && !(path in ofFan) && !(chassis(path) in incomplete)) {
				printFan(r, r, percent[r])
			}
		} else if (units == "Cel" || (type == "Temperature" && units == "")) {
			if (kind != "powerSensors") {
				print "temperature", path, cell[r, SYSTEM], cell[r, NAME], cell[r, UPPER_CAUTION], cell[r, UPPER_CRITICAL], cell[r, READING_BASIS], cell[r, READING]
			}
		} else if (units == "V" || (type == "Voltage" && units == "")) {
			if (kind != "thermalSensors") {
				print "voltage", path, cell[r, SYSTEM], cell[r, NAME], cell[r, LOWER_CAUTION], cell[r, LOWER_CRITICAL], cell[r, UPPER_CAUTION], cell[r, UPPER_CRITICAL]
			}
		}
	}
	count = 0
	delete seen
	delete row
	delete ofFan
	delete rotor
	delete answered
	delete asked
	delete incomplete
}

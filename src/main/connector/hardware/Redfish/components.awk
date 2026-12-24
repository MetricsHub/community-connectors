# Sorts the members of the Fans, PowerSupplies and Sensors collections into the monitors they give.
# In:  JsonID;Kind;<System>;Path;Name;State;ReadingType;ReadingUnits;SpeedRPM;LowerCaution;LowerCritical;UpperCaution;
#      UpperCritical;SpeedPercent;DataSourceUri;SecondaryDataSourceUri;PowerSupplyType;PowerCapacityWatts;Model;
#      FirmwareVersion;SerialNumber
# Out: Monitor;Path;<System>;Name;LowDegraded;LowCritical;HighDegraded;HighCritical;MaxPercent;LowDegradedPercent;
#      LowCriticalPercent;PowerSupplyType;PowerCapacityWatts;Model;FirmwareVersion;SerialNumber
{
	# OpenBMC reports a tachometer in percent, with its speed in SpeedRPM: null while the host is off
	percentTachometer = ($7 == "Percent" && $9 != "")
	for (i = 1; i <= 21; i++) {
		if ($i == "NULL") {
			$i = ""
		}
	}
}

# The sensors of the speed of a fan: the fan itself reports it, and an empty slot has none
$2 == "fans" {
	answered[$4] = 1
	if ($15 != "") {
		ofFan[$15] = 1
	}
	# The second rotor is a fan of its own: the fan does not report its status
	if ($16 != "") {
		if ($6 == "Absent") {
			ofFan[$16] = 1
		} else {
			rotor[$16] = 1
		}
	}
}

# Exclude only the empty slots, and what two chassis share
$6 == "Absent" || $4 == "" || ($4 in seen) {
	next
}

{
	seen[$4] = 1
	count++
	for (i = 1; i <= 21; i++) {
		cell[count, i] = $i
	}
	row[$4] = count
	percent[count] = ($7 == "Percent" || $8 == "%")
	tachometer[count] = percentTachometer
}

function chassis(path) {
	sub(/\/(ThermalSubsystem|Sensors)\/.*/, "", path)
	return path
}

# Prints a fan with the thresholds of the sensor of row s, in percent or in RPM. OpenBMC keeps the thresholds in RPM for a
# reading in percent: above 100, they are no percentage
function printFan(r, s, hasPercent) {
	low = s ? cell[s, 10] : ""
	critical = s ? cell[s, 11] : ""
	inPercent = s && percent[s] && low + 0 <= 100 && critical + 0 <= 100
	print "fan", cell[r, 4], cell[r, 3], cell[r, 5], (inPercent ? "" : low), (inPercent ? "" : critical), "", "", (hasPercent ? 100 : ""), (inPercent ? low : ""), (inPercent ? critical : ""), "", "", "", "", ""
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
		kind = cell[r, 2]
		type = cell[r, 7]
		units = cell[r, 8]
		if (kind == "fans") {
			printFan(r, row[cell[r, 15]], cell[r, 14] != "" || cell[r, 15] != "")
		} else if (kind == "powerSupplies") {
			print "power_supply", cell[r, 4], cell[r, 3], cell[r, 5], "", "", "", "", "", "", "", cell[r, 17], cell[r, 18], cell[r, 19], cell[r, 20], cell[r, 21]
		} else if (type == "Rotational" || units == "RPM" || cell[r, 9] != "" || tachometer[r] || (cell[r, 4] in rotor)) {
			# A tachometer that no fan refers to. ReadingType and SpeedRPM are optional
			if (kind != "powerSensors" && !(cell[r, 4] in ofFan) && !(chassis(cell[r, 4]) in incomplete)) {
				printFan(r, r, percent[r])
			}
		} else if (units == "Cel" || (type == "Temperature" && units == "")) {
			if (kind != "powerSensors") {
				print "temperature", cell[r, 4], cell[r, 3], cell[r, 5], cell[r, 10], cell[r, 11], cell[r, 12], cell[r, 13], "", "", "", "", "", "", "", ""
			}
		} else if (units == "V" || (type == "Voltage" && units == "")) {
			if (kind != "thermalSensors") {
				print "voltage", cell[r, 4], cell[r, 3], cell[r, 5], cell[r, 10], cell[r, 11], cell[r, 12], cell[r, 13], "", "", "", "", "", "", "", ""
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

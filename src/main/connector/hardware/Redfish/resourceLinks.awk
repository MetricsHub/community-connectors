# The resources of each chassis that hold its fans, temperatures, voltages and power supplies.
# In:  JsonID;<Chassis>;<System>;Thermal;ThermalSubsystem;Power;PowerSubsystem;Sensors (the links the chassis declares)
# Out: Kind;<System>;Path
#   thermal, power, thermalMetrics: resources read as they are
#   fans, powerSupplies, sensors, thermalSensors, powerSensors: collections, whose members are read one by one
#
# A chassis may serve the same fan or sensor twice, in the deprecated Thermal and Power and in the resources that replace
# them. Only what it declares makes the choice, never what answers: the IDs would change with a failed request. The
# deprecated resource comes first. A resource that the chassis does not declare is not tried: its 404 would make every
# discovery partial, and a removed component would never be reported missing.
{
	for (i = 1; i <= 8; i++) {
		if ($i == "NULL") {
			$i = ""
		}
	}
	if ($2 == "") {
		# An empty Chassis collection gives one row without path
		next
	}
	sub(/\/+$/, "", $5)
	sub(/\/+$/, "", $7)
	thermal = ($4 != "")
	power = ($6 != "")

	if (thermal) {
		print "thermal", $3, $4
	} else if ($5 != "") {
		print "thermalMetrics", $3, $5 "/ThermalMetrics"
		print "fans", $3, $5 "/Fans"
	}
	if (power) {
		print "power", $3, $6
	} else if ($7 != "") {
		print "powerSupplies", $3, $7 "/PowerSupplies"
	}
	if ($8 != "" && !(thermal && power)) {
		print (thermal ? "powerSensors" : power ? "thermalSensors" : "sensors"), $3, $8
	}
}

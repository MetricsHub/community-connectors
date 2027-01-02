# The resources of each chassis that hold its fans, temperatures, voltages and power supplies, and its drives.
# In:  input, the answers of the chassis, each in "value". systemCollection, the collection of the systems
# Out: Kind;<System>;Path
#   thermal, power, thermalMetrics: resources read as they are
#   fans, powerSupplies, sensors, thermalSensors, powerSensors: collections, whose members are read one by one
#   drive: a drive that the chassis links to
#
# A chassis may serve the same fan or sensor twice, in the deprecated Thermal and Power and in the resources that replace
# them. Only what it declares makes the choice, never what answers: the IDs would change with a failed request. The
# deprecated resource comes first. A resource that the chassis does not declare is not tried: its 404 would make every
# discovery partial, and a removed component would never be reported missing.
function printLinks(chassis,  parent, thermal, thermalSubsystem, power, powerSubsystem, sensors, i) {
	# A chassis that names no system (a drive backplane) belongs to the only system of the service, if there is only one
	parent = chassis["Links"]["ComputerSystems"][0]["@odata.id"]
	if (parent == "" && length(systemCollection["Members"]) == 1) {
		parent = systemCollection["Members"][0]["@odata.id"]
	}
	thermal = chassis["Thermal"]["@odata.id"]
	thermalSubsystem = chassis["ThermalSubsystem"]["@odata.id"]
	power = chassis["Power"]["@odata.id"]
	powerSubsystem = chassis["PowerSubsystem"]["@odata.id"]
	sensors = chassis["Sensors"]["@odata.id"]
	sub(/\/+$/, "", thermalSubsystem)
	sub(/\/+$/, "", powerSubsystem)

	if (thermal != "") {
		print "thermal", parent, thermal
	} else if (thermalSubsystem != "") {
		print "thermalMetrics", parent, thermalSubsystem "/ThermalMetrics"
		print "fans", parent, thermalSubsystem "/Fans"
	}
	if (power != "") {
		print "power", parent, power
	} else if (powerSubsystem != "") {
		print "powerSupplies", parent, powerSubsystem "/PowerSupplies"
	}
	if (sensors != "" && (thermal == "" || power == "")) {
		print (thermal != "" ? "powerSensors" : power != "" ? "thermalSensors" : "sensors"), parent, sensors
	}
	for (i = 0; i < length(chassis["Links"]["Drives"]); i++) {
		if (chassis["Links"]["Drives"][i]["@odata.id"] != "") {
			print "drive", parent, chassis["Links"]["Drives"][i]["@odata.id"]
		}
	}
}

BEGIN {
	for (i = 0; i < length(input); i++) {
		printLinks(input[i]["value"])
	}
}

# The health and the readings of the fans, temperatures, voltages and power supplies.
# In:  resources, the Thermal, Power and ThermalMetrics resources: Kind;<System>;Path in "entry", the answer in "value"
#      members, the other components that the discovery kept: Monitor;ID in "entry", the answer in "value"
# Out: one monitor per row, with the columns of its type:
#      fan;ID;Health;State;SpeedRPM;SpeedPercent
#      temperature;ID;Health;Name;ReadingBasis;Reading;State
#      voltage;ID;Health;State;Reading
#      power_supply;ID;Health

# What is not Enabled (StandbyOffline while the host is off, ...) has no valid reading
function valid(component, reading) {
	return component["Status"]["State"] ~ /^(Enabled)?$/ ? reading : ""
}

function printFan(fan, id, rpm, percent) {
	print "fan", id, fan["Status"]["Health"], fan["Status"]["State"], valid(fan, rpm), valid(fan, percent)
}

function printThermalFan(fan, id,  reading, max) {
	# Convert the Reading into a percentage of the maximum speed. Without a Reading, there is no ratio: a speed ratio of 0
	# would be a failed fan. Without a maximum, there is none either
	reading = fan["Reading"]
	max = fan["MaxReadingRange"]
	if (tolower(fan["ReadingUnits"]) == "percent") {
		printFan(fan, id, "", reading)
	} else {
		printFan(fan, id, reading, reading != "" && max + 0 > 0 ? reading / max * 100 : "")
	}
}

# A Fan has both speeds. A tachometer has its speed in SpeedRPM, or in Reading unless this one is a percentage
function printFanMember(fan, id,  rpm, percent, isPercent) {
	rpm = fan["SpeedPercent"]["SpeedRPM"]
	percent = fan["SpeedPercent"]["Reading"]
	isPercent = fan["ReadingType"] == "Percent" || fan["ReadingUnits"] == "%"
	if (rpm == "") {
		rpm = fan["SpeedRPM"]
	}
	if (rpm == "" && !isPercent) {
		rpm = fan["Reading"]
	}
	if (percent == "" && isPercent) {
		percent = fan["Reading"]
	}
	printFan(fan, id, rpm, percent)
}

function printTemperature(sensor, id, name, reading) {
	print "temperature", id, sensor["Status"]["Health"], name, sensor["ReadingBasis"], valid(sensor, reading), sensor["Status"]["State"]
}

function printVoltage(sensor, id, reading) {
	print "voltage", id, sensor["Status"]["Health"], sensor["Status"]["State"], valid(sensor, reading)
}

function printResource(resource, path,  i) {
	for (i = 0; i < length(resource["Fans"]); i++) {
		printThermalFan(resource["Fans"][i], path "#/Fans/" resource["Fans"][i]["MemberId"])
	}
	for (i = 0; i < length(resource["Temperatures"]); i++) {
		printTemperature(resource["Temperatures"][i], path "#/Temperatures/" resource["Temperatures"][i]["MemberId"], resource["Temperatures"][i]["Name"], resource["Temperatures"][i]["ReadingCelsius"])
	}
	for (i = 0; i < length(resource["TemperatureReadingsCelsius"]); i++) {
		printMetricsTemperature(resource["TemperatureReadingsCelsius"][i], path)
	}
	for (i = 0; i < length(resource["Voltages"]); i++) {
		printVoltage(resource["Voltages"][i], path "#/Voltages/" resource["Voltages"][i]["MemberId"], resource["Voltages"][i]["ReadingVolts"])
	}
	for (i = 0; i < length(resource["PowerSupplies"]); i++) {
		print "power_supply", path "#/PowerSupplies/" resource["PowerSupplies"][i]["MemberId"], resource["PowerSupplies"][i]["Status"]["Health"]
	}
}

function printMetricsTemperature(metric, path) {
	printTemperature(metric, path "#/TemperatureReadingsCelsius/" (metric["DataSourceUri"] != "" ? metric["DataSourceUri"] : metric["DeviceName"]), metric["DeviceName"], metric["Reading"])
}

function printMember(member, monitor, id) {
	if (monitor == "fan") {
		printFanMember(member, id)
	} else if (monitor == "temperature") {
		printTemperature(member, id, member["Name"], member["Reading"])
	} else if (monitor == "voltage") {
		printVoltage(member, id, member["Reading"])
	} else {
		print monitor, id, member["Status"]["Health"]
	}
}

BEGIN {
	for (i = 0; i < length(resources); i++) {
		printResource(resources[i]["value"], resources[i]["entry"][2])
	}
	for (i = 0; i < length(members); i++) {
		if ("value" in members[i]) {
			printMember(members[i]["value"], members[i]["entry"][0], members[i]["entry"][1])
		}
	}
}

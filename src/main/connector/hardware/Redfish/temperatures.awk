# Tells the temperatures from the sensors that give a number of degrees left, or a difference between two temperatures.
# The discovery and the collect both use it, to decide the same way.
# In:  temperature;ID;...;Name;ReadingBasis;Reading;...
# Out: temperature;ID;...;Name;Kind;Reading;... with the kind temperature, margin or delta. A margin is the number of degrees
#      left. The other rows are left as they are
$1 == "temperature" {
	id = $2
	sub(/.*\//, "", id)
	name = $4 " " id
	lowerName = tolower(name)
	kind = "temperature"
	# Huawei and xFusion: "Cpu1 Margin" is the distance to the fan control threshold (Tcontrol), below the limit of the CPU
	if ($5 == "Delta" || tolower($4) ~ /^cpu ?[0-9]+ margin$/) {
		kind = "delta"
	} else if ($5 == "Headroom" || lowerName ~ /(^|[^a-z])t_?limit([^a-z]|$)/ || name ~ /TLimit/) {
		# Goes down to 0, and below 0 once the limit is passed
		kind = "margin"
	} else if (lowerName ~ /margin|mrgn|mgn([^a-z]|$)/ || ($6 != "" && $6 + 0 <= 0 && lowerName ~ /(^|[^a-z])dts([^a-z]|$)/)) {
		# Intel margins go from a negative value up to 0, the others go down to 0. A DTS above 0 is a temperature
		kind = "margin"
		if ($6 + 0 < 0) {
			$6 = -$6
		}
	}
	$5 = kind
}

{
	print
}

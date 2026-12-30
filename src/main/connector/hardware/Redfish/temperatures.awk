# Tells the temperatures from the sensors that give a number of degrees left, or a difference between two temperatures.
# The discovery and the collect both use it, to decide the same way.
# In:  Path;Name;ReadingBasis;Reading;...
# Out: Path;Name;Kind;Reading;... with the kind temperature, margin or delta. A margin is the number of degrees left
{
	id = $1
	sub(/.*\//, "", id)
	name = $2 " " id
	lowerName = tolower(name)
	if ($4 == "NULL") {
		$4 = ""
	}
	kind = "temperature"
	# Huawei and xFusion: "Cpu1 Margin" is the distance to the fan control threshold (Tcontrol), below the limit of the CPU
	if ($3 == "Delta" || tolower($2) ~ /^cpu ?[0-9]+ margin$/) {
		kind = "delta"
	} else if ($3 == "Headroom" || lowerName ~ /(^|[^a-z])t_?limit([^a-z]|$)/ || name ~ /TLimit/) {
		# Goes down to 0, and below 0 once the limit is passed
		kind = "margin"
	} else if (lowerName ~ /margin|mrgn|mgn([^a-z]|$)/ || ($4 != "" && $4 + 0 <= 0 && lowerName ~ /(^|[^a-z])dts([^a-z]|$)/)) {
		# Intel margins go from a negative value up to 0, the others go down to 0. A DTS above 0 is a temperature
		kind = "margin"
		if ($4 + 0 < 0) {
			$4 = -$4
		}
	}
	$3 = kind
	print
}

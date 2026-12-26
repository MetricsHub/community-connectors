BEGIN {
	DName = ""
	FName = ""
	Value = ""
	Min = ""
}

# Prints the fan read so far, if any (not every driver reports fanN_pulses), and resets its values for the next fan.
# 0 RPM is an empty fan header until the fan is seen spinning: from then on, it is a stopped fan. The fan of a graphics
# card stops when the card is idle: 0 RPM is never reported for it.
# spinning is kept from one run to the next (persistent: true): do not set it in BEGIN
function printFan(  id) {
	if (FName != "") {
		id = DName "-" FName
		if (Value > 0) {
			spinning[id] = 1
		} else if (Value < 0 || !(id in spinning) || DName ~ /^(amdgpu|i915|nouveau|radeon|xe)-/) {
			Value = ""
		}
		print id, Value, Min
	}
	FName = ""
	Value = ""
	Min = ""
}

# A blank line, or a line that is not indented (a chip, or the label of a feature), ends the fan read so far
NF == 0 || $0 !~ /^[ \t]/ {
	printFan()
}

{
	if (NF == 1 && $1 !~ /:/) {
		DName = $1
	}
	if (NF == 2) {
		if ($1 ~ /^fan[0-9]+_input:$/) {
			# fanN, the name of the fan, whatever its label
			FName = $1
			sub(/_input:$/, "", FName)
			Value = $2
		}
		if ($1 ~ /^fan[0-9]+_min:$/) {
			Min = $2
			if (Min <= 0) {
				Min = ""
			}
		}
	}
}

END {
	printFan()
}

BEGIN {
	DName = ""
	FName = ""
	Value = ""
	Min = ""
	Max = ""
	Alarm = ""
}

# Prints the fan read so far, if any (not every driver reports fanN_pulses), and resets its values for the next fan
function printFan() {
	if (FName != "") {
		print DName "-" FName, Value, Min, Max, Alarm
	}
	FName = ""
	Value = ""
	Min = ""
	Max = ""
	Alarm = ""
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
			if (Value <= 0) {
				Value = ""
			}
		}
		if ($1 ~ /^fan[0-9]+_min:$/) {
			Min = $2
			if (Min <= 0) {
				Min = ""
			}
		}
		if ($1 ~ /^fan[0-9]+_max:$/) {
			Max = $2
			if (Max <= 0) {
				Max = ""
			}
		}
		if ($1 ~ /^fan[0-9]+_alarm:$/) {
			Alarm = $2
			if (Alarm <= 0) {
				Alarm = ""
			}
		}
	}
}

END {
	printFan()
}


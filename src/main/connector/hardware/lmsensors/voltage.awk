BEGIN {
	FS = " "
	Name = ""
	Type = ""
	Unit = ""
	Value = ""
	Lower = ""
	Upper = ""
}

{
	if (NF == 1 && $0 !~ /:/) {
		Name = $1
	}
	if ($3 ~ /V/) {
		Value = $2
		Unit = $3
		if (Unit == "V") {
			Value = Value * 1000
		}
		Lower = $6
		gsub(/\+/, "", Lower)
		# gsub() makes a text: + 0 compares as a number ("0.00", or "" when there is no min)
		if (Lower + 0 == 0) {
			Lower = ""
		} else {
			Lower = Lower * 1000
		}
		Upper = $10
		gsub(/\+/, "", Upper)
		if (Upper + 0 == 0) {
			Upper = ""
		} else {
			Upper = Upper * 1000
		}
		Type = $1
		gsub(/:/, "", Type)
		print Name "-" Type, Type, Value, Lower, Upper
	}
}


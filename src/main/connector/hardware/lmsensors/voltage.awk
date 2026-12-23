BEGIN {
	FS = " "
}

# The limit of that name on the line, in mV ("min" or "max", not "crit min" nor "lowest"), empty when there is none or when it is 0
function limit(name,   text) {
	if (!match($0, "[(,] *" name " = *[-+]?[0-9.]+ V")) return ""
	text = substr($0, RSTART, RLENGTH)
	gsub(/^.*= *| V$/, "", text)
	return text + 0 == 0 ? "" : text * 1000
}

NF == 1 && $0 !~ /:/ {
	Name = $1
}

# The label can contain spaces: "+12 Voltage:  +12.21 V  (min = +10.20 V, max = +13.80 V)"
match($0, /: *[-+]?[0-9.]+ m?V/) {
	Type = substr($0, 1, RSTART - 1)
	sub(/ +$/, "", Type)
	split(substr($0, RSTART + 1, RLENGTH - 1), reading, " ")
	print Name "-" Type, Type, reading[1] * (reading[2] == "V" ? 1000 : 1), limit("min"), limit("max")
}

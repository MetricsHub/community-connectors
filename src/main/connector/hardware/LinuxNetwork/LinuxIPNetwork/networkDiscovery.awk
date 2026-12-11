BEGIN {
	ifIndex = ""
}

# 7: ipsec1@eno1: <NOARP,UP,LOWER_UP> ...: the interface is known by its index, ip writes the parent of a link
# after a @ and a name may hold a @ too
$1 ~/^[0-9]+:/ && $2 ~ /^.*:/ {
	ifIndex = $1
	sub(":", "", ifIndex)
	ports[ifIndex] = ifIndex
	if ($2 ~ /UP/ || $3 ~ /UP/) {
		portActive[ifIndex] = 1
	}
}

$1 ~ /link.ether/ {
	macAddress[ifIndex] = $2
}

/ +inet [0-9]+/ {
	ipAddress[ifIndex] = $2
	gsub("/.*", "", ipAddress[ifIndex])
}

(/ UP /) {
	portActive[ifIndex] = 1
}

END {
	for (ifIndex in ports) {
		if (ports[ifIndex] != "" && portActive[ifIndex] == 1) {
			print ifIndex, macAddress[ifIndex], ipAddress[ifIndex]
		}
	}
}

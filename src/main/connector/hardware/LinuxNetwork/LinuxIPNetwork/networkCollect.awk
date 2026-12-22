BEGIN {
	transmitPackets = ""
	transmitErrors = ""
	receivePackets = ""
	receiveErrors = ""
	transmitBytes = ""
	receiveBytes = ""
	ipState = ""
}

# The interface name, written before the output of ip, which writes ipsec1@eno1 for the link ipsec1 of parent eno1
NR == 1 {
	deviceID = $0
	next
}

$1 ~/^[0-9]+:/ && $2 ~ /^.*:/ {
	found = 1
	ipState = ""
	if (match($0, / state [A-Z_]+ /)) {
		ipState = substr($0, RSTART + 7, RLENGTH - 8)
	}
	# A WireGuard, IPsec or TUN link stays in state UNKNOWN, and ethtool does not run on it: its carrier (LOWER_UP) tells
	if (ipState == "UNKNOWN") {
		ipState = ($3 ~ /[<,]LOWER_UP[,>]/) ? "UP" : "DOWN"
	}
}

# The VF blocks of an SR-IOV port also have RX: and TX: lines, without errors
$1 ~ /RX:/ && $2 ~ /bytes/ && $3 ~ /packets/ && $4 ~ /errors/ {
	getline
	receiveBytes = $1
	receivePackets = $2
	receiveErrors = $3
}

$1 ~ /TX:/ && $2 ~ /bytes/ && $3 ~ /packets/ && $4 ~ /errors/ {
	getline
	transmitBytes = $1
	transmitPackets = $2
	transmitErrors = $3
}

# No row for an interface that ip no longer shows: it has gone since the discovery
END {
	if (found) print deviceID, receivePackets, transmitPackets, (receiveErrors + transmitErrors), receiveBytes, transmitBytes, ipState
}
# Input: the upsAlarmDescr column of upsAlarmTable, one active alarm per line, as an OID.
# Output: a single row with the worst status of the alarms, after MSHW, the constant key of the joins:
# MSHW;Status;StatusInformation
BEGIN {
	# The well-known alarms of RFC 1628 (1.3.6.1.2.1.33.1.6.3.n): severity (0 = ok, 1 = degraded, 2 = failed) and name
	split("2 Battery Bad|1 On Battery|1 Low Battery|2 Depleted Battery|1 Temperature Bad|1 Input Bad|2 Output Bad|2 Output Overload|1 On Bypass|1 Bypass Bad|0 Output Off As Requested|0 UPS Off As Requested|2 Charger Failed|1 UPS Output Off|1 UPS System Off|2 Fan Failure|2 Fuse Failure|2 General Fault|2 Diagnostic Test Failed|2 Communications Lost|2 Awaiting Power|1 Shutdown Pending|2 Shutdown Imminent|0 Test In Progress", alarms, "|")
	split("ok degraded failed", statuses, " ")
	worst = -1
	information = ""
}

{
	oid = $1
	sub(/^\./, "", oid)
	alarm = ""
	if (oid ~ /^1\.3\.6\.1\.2\.1\.33\.1\.6\.3\.[0-9]+$/) {
		sub(/^.*\./, "", oid)
		alarm = alarms[oid + 0]
	}
	# An alarm of the vendor, or one that could not be read: its severity is not known
	if (alarm == "") alarm = "2 Alarm " ($1 == "" ? "not identified" : $1)
	severity = substr(alarm, 1, 1) + 0
	if (severity > worst) worst = severity
	information = information (information == "" ? "" : " - ") substr(alarm, 3)
}

END {
	if (worst >= 0) print "MSHW", statuses[worst + 1], information
}

NR == 1 {
	for (i = 0; i < length(entities); i++) {
		id = entities[i][0]
		parent[id] = entities[i][2]
		class[id] = entities[i][3]
		fru[id] = entities[i][9] == 1
	}
}

# Climb entPhysicalContainedIn to the nearest replaceable part (FRU): the fan tray or the power supply, not the chassis
{
	id = $3
	for (n = 0; n < 10 && (id in parent) && !fru[id]; n++) id = parent[id]
	if (!fru[id] || class[id] == 3) id = "none"
	print id, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $1
}

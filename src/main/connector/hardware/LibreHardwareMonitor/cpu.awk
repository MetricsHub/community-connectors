# Keep the clock of each core only: not the bus, fabric or memory clocks, nor "Core #1 (Effective)" or "Cores (Average)"
($1 !~ /Core/ || $1 ~ /\(/) {
	next
}

{
	if (clockCount[$2] == "") {
		clockCount[$2] = 0
		clockSum[$2] = 0
	}
	clockCount[$2] = clockCount[$2] + 1
	clockSum[$2] = clockSum[$2] + $3
}

# Print the result at the end
END {
	for (cpuId in clockCount) {
		print cpuId, (clockSum[cpuId] / clockCount[cpuId])
	}
}


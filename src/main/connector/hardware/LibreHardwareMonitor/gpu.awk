{
	if ($2 ~ /gpu-/) {
		gpuId = $2
		gpuIds[gpuId] = gpuId
	}
	if ($1 ~ /D3D Video Decode/) {
		gpuId = $2
		VideoDecode[gpuId] = $3
	}
	if ($1 ~ /D3D Video Encode/) {
		gpuId = $2
		VideoEncode[gpuId] = $3
	}
	# "GPU Power" on an integrated Intel GPU. NVIDIA GPUs also have a Load sensor of that name
	if ($1 ~ /^GPU (Package|Power)$/ && $4 == "Power") {
		gpuId = $2
		PowerConsumption[gpuId] = $3
	}
	if ($1 ~ /GPU PCIe Tx/) {
		gpuId = $2
		TransmittedBytes[gpuId] = $3
	}
	if ($1 ~ /GPU PCIe Rx/) {
		gpuId = $2
		ReceivedBytes[gpuId] = $3
	}
	if ($1 ~ /GPU Core/ && $4 ~ /Load/) {
		gpuId = $2
		UsedTimePercent[gpuId] = $3
	}
	# Not the Load sensor "GPU Memory": it is the activity of the memory controller on AMD GPUs
	if ($1 == "GPU Memory Used") {
		gpuId = $2
		MemoryUsed[gpuId] = $3
	}
	if ($1 == "GPU Memory Total") {
		gpuId = $2
		MemoryTotal[gpuId] = $3
	}
}

END {
	for (gpuId in gpuIds) {
		memory = (MemoryUsed[gpuId] != "" && MemoryTotal[gpuId] > 0) ? MemoryUsed[gpuId] * 100 / MemoryTotal[gpuId] : ""
		print gpuId, VideoDecode[gpuId], VideoEncode[gpuId], memory, PowerConsumption[gpuId], ReceivedBytes[gpuId], TransmittedBytes[gpuId], UsedTimePercent[gpuId]
	}
}


# An answer that is not JSON (the HTML page of a busy BMC) is a failure: it must neither lose the other answers, nor
# remove what it describes
NF && !read {
	read = 1
	json = /^[ \t]*[{\[]/
}

{
	print
}

END {
	if (!json) {
		exit 1
	}
}

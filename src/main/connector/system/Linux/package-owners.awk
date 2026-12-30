# Lists the packages that a path belongs to, from the answers of dpkg-query -S and rpm -qf: path;package
# paths[0]: the paths looked up with dpkg, the path, the file it links to

function unquote(text) { gsub(/'/, "", text); return text }

/^##[A-Z]+##$/ { section = $0; gsub(/#/, "", section); next }

# libc6:amd64, libc6:i386: /usr/share/doc/libc6
section == "DPKG" && !/^(diversion by|local diversion) / && match($0, /: \//) {
  byDpkg[substr($0, RSTART + 2)] = substr($0, 1, RSTART - 1)
  next
}

# The packages of the path, an empty line, then those of the file it links to.
# rpm also says which path belongs to no package, or does not exist.
section == "RPM" && $0 == "" { linked = 1; next }
section == "RPM" && /^[^ ]+-[^ -]+-[^ -]+$/ { byRpm[linked + 0] = byRpm[linked + 0] " " $0; next }

END {
  # The first path that belongs to a package
  count = split(unquote(paths[0][0]), candidates, " ")
  for (i = 1; i <= count && list == ""; i++) if (candidates[i] in byDpkg) { file = candidates[i]; list = byDpkg[file] }
  gsub(/,/, "", list)
  for (i = 0; i <= 1 && list == ""; i++) if (i in byRpm) { file = unquote(paths[0][i + 1]); list = byRpm[i] }
  count = split(list, names, " ")
  for (i = 1; i <= count; i++) if (names[i] ~ /^[A-Za-z0-9_][A-Za-z0-9_.+:~^-]*$/) print file, names[i]
}

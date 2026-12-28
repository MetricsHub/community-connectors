# Lists the packages of dpkg, rpm, snap and flatpak, from the sections of the installedPackages tool.
# name;version;architecture;installed;vendor;source;installTime (seconds since the epoch, to sort on)

function package(name, version, architecture, time, vendor, source) {
  # rpm writes (none) for a missing tag
  if (architecture == "(none)") architecture = ""
  if (vendor == "(none)") vendor = ""
  sub(/^0:/, "", version)
  print name, version, architecture, (time ? strftime("%Y-%m-%dT%H:%M:%SZ", time, 1) : ""), vendor, source, time
  found = 1
}

BEGIN { FS = "\t" }

/^##[A-Z]+##$/ { section = $0; gsub(/#/, "", section); next }

# When a package was installed: its time, in seconds since the epoch, and one of
# /var/lib/dpkg/info/<name>.list, /var/lib/snapd/snaps/<name>_<revision>.snap, .../<name>/<architecture>/<branch>/active
section == "DATES" && match($0, /^[0-9]+ /) {
  name = substr($0, RLENGTH + 1)
  if (sub(/\/active$/, "", name)) sub(/^\/var\/lib\/flatpak\/[a-z]+\//, "", name)
  else { sub(/^.*\//, "", name); sub(/\.(list|snap)$/, "", name) }
  installTime[name] = substr($0, 1, RLENGTH - 1)
  next
}

# Not the packages that are removed, whose configuration files remain
section == "DPKG" && NF == 5 {
  if ($4 ~ / (config-files|not-installed)$/) next
  # libssl3:amd64: the architecture has its own column. The list of files may be named without it.
  name = $1; sub(/:.*$/, "", name)
  package(name, $2, $3, ($1 in installTime) ? installTime[$1] : installTime[name], $5, "dpkg")
  next
}

# gpg-pubkey is not a package, but a key that rpm trusts
section == "RPM" && NF == 5 {
  if ($1 != "gpg-pubkey") package($1, $2, $3, $4, $5, "rpm")
  next
}

# hello-world  6.4  29  latest/stable  canonical**  -
section == "SNAP" && split($0, cell, " ") >= 6 && cell[1] != "Name" {
  sub(/\*+$/, "", cell[5])
  package(cell[1], cell[2], "", installTime[cell[1] "_" cell[3]], cell[5], "snap")
  next
}

# Many runtimes have no version, only a branch
section == "FLATPAK" && NF == 5 {
  package($1, $2 == "" ? $4 : $2, $3, installTime[$1 "/" $3 "/" $4], $5, "flatpak")
  next
}

# The errors come first, or the limit of the number of packages would remove them
section ~ /^(DPKG|RPM)$/ && $0 != "" || section == "FLATPAK" && /^error: / {
  print "(message) " $0, "", "", "", "", "", 9999999999
  found = 1
}

END { if (!found) exit 2 }

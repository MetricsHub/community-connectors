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

BEGIN {
  FS = "\t"
  # The latest installation of each package, from the files that snap and flatpak write then: path;name;size;lastModified
  for (i = 0; i < length(installFiles); i++) {
    # /var/lib/snapd/snaps/hello-world_29.snap is hello-world_29, and
    # /var/lib/flatpak/app/org.gnome.Maps/x86_64/stable/<commit>/deploy is org.gnome.Maps/x86_64/stable
    name = installFiles[i][0]
    if (sub(/^\/var\/lib\/flatpak\/[a-z]+\//, "", name)) sub(/\/[^\/]+\/deploy$/, "", name)
    else { sub(/^.*\//, "", name); sub(/\.snap$/, "", name) }
    if (installFiles[i][3] + 0 > installTime[name] + 0) installTime[name] = installFiles[i][3]
  }
}

/^##[A-Z]+##$/ { section = $0; gsub(/#/, "", section); next }

# The SSH server says so before the output of a command, for a user without a home directory
/^Could not chdir to home directory / { next }

# The answer of the shell when the host does not have the command: sh: 1: rpm: not found, zsh:1: command not found: rpm
/(dpkg-query|rpm|flatpak): (command )?not found|(command not found|Unknown command): / { next }

# Not the packages that are removed, whose configuration files remain
section == "DPKG" && NF == 6 {
  if ($4 ~ / (config-files|not-installed)$/) next
  # libssl3:amd64: the architecture has its own column
  name = $1; sub(/:.*$/, "", name)
  package(name, $2, $3, $5, $6, "dpkg")
  next
}

# gpg-pubkey is not a package, but a key that rpm trusts
section == "RPM" && NF == 5 {
  if ($1 != "gpg-pubkey") package($1, $2, $3, $4, $5, "rpm")
  next
}

# hello-world  6.4  29  latest/stable  canonical**  -
section == "SNAP" && split($0, cell, " ") >= 6 && cell[3] ~ /^x?[0-9]+$/ {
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

# Finds the package manager that updates the host, from the commands that it has:
# apt is /usr/bin/apt (or apt is hashed (/usr/bin/apt)), and the size of the status file of dpkg: 1048576 /var/lib/dpkg/status
# and the file that dnf links to: /usr/bin/dnf5
# manager;command;securityOption

/^\/[^ ]+$/ { dnf = $0; sub(/^.*\//, "", dnf); next }
{ gsub(/[()]/, ""); for (i = 1; i <= NF; i++) if ($i ~ /^\/.*\/[^\/]+$/) { name = $i; sub(/^.*\//, "", name); has[name] = 1 } }
$2 == "/var/lib/dpkg/status" { hasDebianPackages = $1 > 0 }

END {
  if (has["apt"] && hasDebianPackages) print "apt", "apt", ""
  else if (has["zypper"]) print "zypper", "zypper", ""
  # dnf is dnf-3 (dnf 4) or dnf5, and Fedora may have both
  else if (has["dnf"] && dnf != "dnf5") print "dnf", "dnf -C -q", "--security"
  # Without root, dnf5 would copy the metadata to the home directory of the user (100 MB), and read that copy.
  # Here, it reads those of the host, and only writes its log in the home directory, as dnf 4 does in /var/tmp.
  else if (has["dnf5"]) print "dnf", "dnf5 -C -q --setopt=cachedir=/var/cache/libdnf5 --setopt=build_cache=0", "--security"
  # Without waiting for the lock of another yum, that root needs
  else if (has["yum"]) print "dnf", "yum -C -q --setopt=exit_on_lock=1", "security"
  else exit 2
}

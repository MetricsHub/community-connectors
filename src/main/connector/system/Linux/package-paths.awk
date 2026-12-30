# Says which paths to look up in the databases of dpkg and rpm to find the package of a file: one row, or none when the
# tool is given the name of a package. The input is the paths of dpkg-query and rpm, the
# size of the status file of dpkg (1048576 /var/lib/dpkg/status), then the file that the path links to.
# paths for dpkg;path for rpm;target for rpm, between single quotes

/^\// { target = $0; next }
/\/dpkg-query\)?$/ { dpkg = 1 }
/\/rpm\)?$/ { rpm = 1 }
$2 == "/var/lib/dpkg/status" { hasDebianPackages = $1 > 0 }

# Only the characters that the path parameter accepts: no quote, and no wildcard, which dpkg would expand
function add(file) {
  if (file ~ /^\/[A-Za-z0-9_.+:~@=,\/-]+$/ && !(file in known)) { known[file] = 1; list = list " '" file "'" }
}

function otherPath(file) { return sub(/^\/usr\//, "/", file) ? file : "/usr" file }

END {
  if (path == "" && package == "") exit 2
  if (!rpm && !(dpkg && hasDebianPackages)) exit 3
  if (path == "") exit
  if (target !~ /^\/[A-Za-z0-9_.+:~@=,\/-]+$/) target = path
  # dpkg only knows the path of the package, which may lack the /usr of the path, or have one more, since /bin and /lib
  # became links to /usr/bin and /usr/lib
  add(path); add(target); add(otherPath(path)); add(otherPath(target))
  print list, "'" path "'", "'" target "'"
}

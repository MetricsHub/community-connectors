# Shows the packages that the packageDetails tool found, and among their files, all, only the libraries, or none.
# owners: path;package, for each package that the path belongs to

function show(text) { lines = lines text "\n" }

# dpkg may know /usr/bin/ls as /bin/ls
function withoutUsr(file) { sub(/^\/usr\//, "/", file); return file }

# dpkg before 1.19.3 does not give the files, and each package has at least a directory
function endFiles() {
  if (noFiles && files != "none") show(title " unknown, the dpkg of this host does not give them")
  noFiles = 0
}

BEGIN {
  title = files == "all" ? "Files:" : "Libraries:"
  if (length(owners)) {
    for (i = 0; i < length(owners); i++) list = list " " owners[i][1]
    print owners[0][0] " belongs to" list "\n"
  }
}

# The SSH server says so before the output of a command, for a user without a home directory
/^Could not chdir to home directory / { next }

/^##(OWNERS|DPKG|RPM)##$/ { endFiles(); section = $0; gsub(/#/, "", section); inPackage = inFiles = removed = 0; next }

# dpkg-query -S also gives the files that dpkg moved aside:
# diversion by dash from: /bin/sh, then diversion by dash to: /bin/sh.distrib
section == "OWNERS" {
  if (/^(local )?diversion .*from: /) { from = $0; sub(/^.* from: /, "", from) }
  if (/^(local )?diversion .*to: /) { sub(/^.* to: /, ""); if (withoutUsr($0) == withoutUsr(path)) original = from }
  next
}

# dpkg also knows the packages that were removed, and those that others only mention
section == "DPKG" && /^##PACKAGE## / {
  endFiles()
  removed = / (config-files|not-installed)$/; inPackage = !removed; inFiles = 0; titled = 0
  if (inPackage) { if (shown++) show(""); fromDpkg = 1 }
  next
}
removed && path != "" && /^Package: / { if (shown++) show(""); show("Package " $2 " is not installed, only its configuration files remain") }
removed { next }
section == "DPKG" && /^##FILES##$/ { inFiles = noFiles = inPackage; next }
section == "DPKG" && inPackage && !inFiles {
  # A field that the package does not have
  if (/^[A-Z][A-Za-z-]*: *$/) next
  if ($1 == "Installed:") $0 = "Installed: " strftime("%Y-%m-%dT%H:%M:%SZ", $2, 1)
  show($0)
  next
}

# A package found with dpkg is not looked for with rpm, which some Debian hosts have too
section == "RPM" && fromDpkg { next }
section == "RPM" && /^Name +: / { if (shown++) show(""); inPackage = 1; inFiles = 0; titled = 0 }
section == "RPM" && inPackage && /^##FILES##$/ { inFiles = 1; next }
section == "RPM" && inPackage && !inFiles { show($0); next }

section == "RPM" && inFiles && files != "none" && /^\(contains no files\)$/ { show($0); next }

# All the files, or the shared libraries: libssl.so.3, ld-linux-x86-64.so.2, _socket.cpython-39-x86_64-linux-gnu.so,
# but not /etc/ld.so.conf, .libcrypto.so.1.1.1k.hmac nor ld.so.8.gz
inFiles && /^ ?\// {
  noFiles = 0
  sub(/^ /, "")
  if (files == "all" || files == "libraries" && !/^\/etc\// && /\.so(\.[0-9][0-9A-Za-z_]*)*$/) {
    if (!titled++) show(title)
    show($0)
  }
  next
}

# The other errors, such as a database that cannot be read, but not a package manager that the host does not have
!inPackage && NF && !/no packages found matching|is not installed$|not found|Unknown command/ { errors = errors $0 "\n" }

END {
  endFiles()
  if (path != "" && !length(owners)) {
    if (original != "") print path " is the file of " original ", moved aside: look for the package of that path"
    else print path " belongs to no package"
  }
  printf "%s%s", lines, errors
  if (path == "" && !shown && errors == "") print "Package " package " is not installed"
}

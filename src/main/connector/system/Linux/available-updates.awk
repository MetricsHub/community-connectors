# Lists the updates that apt, zypper, dnf or yum offer, from the sections of the availableUpdates tool.
# package;architecture;installedVersion;availableVersion;repository;security

function trim(text) { gsub(/^[ \t]+|[ \t]+$/, "", text); return text }

# Any other line, such as a repository that cannot be read
function message(text) {
  if (!(text in known)) { known[text] = 1; messages[++messageCount] = text }
}

# Keeps the highest severity of the security advisories of a package
function secure(key, severity) {
  severity = tolower(severity)
  # Amazon Linux
  if (severity == "medium") severity = "moderate"
  if (!(severity in rank)) severity = "yes"
  if (rank[severity] > rank[security[key]]) security[key] = severity
}

function update(name, architecture, current, available, repository) {
  key = name "." architecture
  if (!(key in newVersion)) keys[++count] = key
  names[key] = name; architectures[key] = architecture; repositories[key] = repository
  oldVersion[key] = current; newVersion[key] = available
}

BEGIN {
  rank["low"] = 1; rank["yes"] = 2; rank["moderate"] = 3; rank["important"] = 4; rank["critical"] = 5
  # When the metadata of the repositories were refreshed or published: path;name;size;lastModified
  for (i = 0; i < length(metadataFiles); i++)
    if (metadataFiles[i][3] + 0 > refreshed) refreshed = metadataFiles[i][3] + 0
}

/^##[A-Z]+##$/ { section = $0; gsub(/#/, "", section); next }
$0 ~ /^[ \t]*$/ { next }
# The SSH server says so before the output of a command, for a user without a home directory
/^Could not chdir to home directory / { next }

# openssl/jammy-updates 3.0.2-0ubuntu1.20 amd64 [upgradable from: 3.0.2-0ubuntu1.6]
# openssl/jammy-security 3.0.2-0ubuntu1.18 amd64
# openssl/now 3.0.2-0ubuntu1.6 amd64 [installed,upgradable to: 3.0.2-0ubuntu1.20]
# openssl/jammy 3.0.2-0ubuntu1 amd64
section == "APT" && $1 ~ /\// && NF >= 3 {
  slash = index($1, "/"); name = substr($1, 1, slash - 1); suites = substr($1, slash + 1)
  if (/\[upgradable from: /) {
    current = $NF; sub(/\]$/, "", current)
    update(name, $3, current, $2, suites)
    pending = name "." $3
  } else if (/\[installed/) pending = ""
  # The versions between the available one and the installed one
  if (pending == name "." $3 && suites ~ /-security(,|$)/) secure(pending, "yes")
  next
}
section == "APT" { if ($0 !~ /^Listing\.\.\.|does not have a stable CLI interface/) message($0); next }

# v | Main Update Repository | curl | 8.6.0-150600.2.2 | 8.14.1-150600.4.40.1 | x86_64
# The first column is a status, v or !, or the name of a repository in the table of the patches
section == "ZYPPER" && split($0, cell, "|") == 6 && length(trim(cell[1])) < 3 {
  if (trim(cell[1]) != "S") update(trim(cell[3]), trim(cell[6]), trim(cell[4]), trim(cell[5]), trim(cell[2]))
  next
}
# The rest is the commands (zypper> or zypper(0)>), the table of the patches with its titles and totals, or messages
section == "ZYPPER" {
  if (!/^zypper(\([0-9]+\))?> |^-+\+-|([|].*){4}|^No updates found|^(Found )?[0-9]+ (applicable )?patch(es)?[ :]|^(Needed software management|The following) updates .*:$/) message($0)
  next
}

# A security patch conflicts with the versions of the packages before its fix:
# Severity : important, then curl.x86_64 < 8.6.0-150600.4.3.1
section == "PATCHES" {
  if ($1 == "Severity") severity = $3
  else if ($2 == "<") secure($1, severity)
  next
}

# The installed packages, from rpm: name.architecture<TAB>version
section == "INSTALLED" {
  version = $2; sub(/^0:/, "", version)
  # The kernel may be installed in several versions
  installed[$1] = ($1 in installed) ? installed[$1] ", " version : version
  # An update may change the architecture, from noarch to x86_64
  name = $1; sub(/\.[^.]*$/, "", name)
  if (!(name in installed)) installed[name] = version
  next
}

# curl.x86_64  8.6.0-1.el9  baseos: a long name or version continues on the next lines, which start with spaces
section == "DNF" {
  if (/^Upgrades$/) next
  if (/^Obsoleting [Pp]ackages/) { obsoleting = 1; next }
  # newpkg.x86_64 2-1 baseos, then the installed packages that it replaces: oldpkg.x86_64 1-1 @anaconda (or installed).
  # Read by groups of 3 words, as a long name or version continues on the next line.
  if (obsoleting) {
    if (!words && /^[^ ]/ && (NF > 3 || $1 !~ /\.[a-z0-9_]+$/)) { message($0); next }
    for (i = 1; i <= NF; i++) {
      word[++words] = $i
      if (words < 3) continue
      words = 0
      if (word[3] !~ /^(@|installed$)/) {
        newKey = word[1]; newPackage = word[1] " " word[2]; newRepository = word[3]
        continue
      }
      if (!(word[1] in newVersion)) {
        dot = match(word[1], /\.[^.]*$/)
        update(substr(word[1], 1, dot - 1), substr(word[1], dot + 1), word[2], newPackage, newRepository)
        replaced[word[1]] = 1
      } else if (word[1] in replaced) newVersion[word[1]] = newVersion[word[1]] ", " newPackage
      if (word[1] in replaced && security[newKey] != "") secure(word[1], security[newKey])
    }
    next
  }
  if (/^[^ ]+\.[a-z0-9_]+( |$)/ && NF <= 3) line = $0
  else if (/^ / && line != "") line = line " " $0
  else { message($0); next }
  if (split(line, cell, " ") == 3) {
    dot = match(cell[1], /\.[^.]*$/)
    name = substr(cell[1], 1, dot - 1)
    update(name, substr(cell[1], dot + 1), (cell[1] in installed) ? installed[cell[1]] : installed[name], cell[2], cell[3])
    line = ""
  }
  next
}

# dnf 4 and yum: RLSA-2026:115016 Important/Sec. expat-2.5.0-9.el9_9.11.x86_64, or security without a severity
# dnf 5: FEDORA-2026-5b05307c5f security Important dnf5-5.2.18.0-7.fc43.x86_64 2026-11-16 00:51:31
section == "ADVISORIES" && ($2 ~ /\/Sec\.$/ || $2 == "security") {
  severity = $2 != "security" ? $2 : (NF == 6 ? $3 : "yes"); sub(/\/.*/, "", severity)
  file = NF >= 5 ? $(NF - 2) : $3
  architecture = file; sub(/^.*\./, "", architecture)
  # yum may write the epoch first: 12:dhclient-4.2.5-68.el7_5.1.x86_64
  sub(/^[0-9]+:/, "", file); sub(/\.[^.]*$/, "", file); sub(/-[^-]*-[^-]*$/, "", file)
  secure(file "." architecture, severity)
}

END {
  # Without a date nor any update, it cannot tell a host that is up to date from one without metadata
  if (!refreshed && !count) exit 3
  print "(metadata) " (refreshed ? "dated " strftime("%Y-%m-%dT%H:%M:%SZ", refreshed, 1) : "of an unknown date, which takes SFTP to read"), "", "", "", "", ""
  for (i = 1; i <= messageCount; i++) print "(message) " messages[i], "", "", "", "", ""
  # The most severe first
  for (level = 5; level >= 0; level--)
    for (i = 1; i <= count; i++) {
      key = keys[i]
      if (rank[security[key]] + 0 == level)
        print names[key], architectures[key], oldVersion[key], newVersion[key], repositories[key], security[key]
    }
}

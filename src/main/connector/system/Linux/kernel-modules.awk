# Lists the running kernel and its loaded modules, from the sections of the kernelModules tool.
# module;version;fileVersion;sizeBytes;usedBy;taint;description;file

/^##[A-Z]+##$/ { section = $0; gsub(/#/, "", section); next }

# Linux 6.1.0-49-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.1.174-1 (2026-06-04)
section == "KERNEL" && $1 == "Linux" {
  build = $0; sub(/^[^ ]+ [^ ]+ /, "", build)
  print "(kernel)", $2, "", "", "", "", build, ""
  next
}

# /sys/module/nvidia/version:550.90.07
section == "VERSIONS" && match($0, /\/version:/) {
  name = substr($0, 1, RSTART - 1); sub(/^.*\//, "", name)
  version[name] = substr($0, RSTART + RLENGTH)
  next
}

# modinfo starts each module with its file name, whose - are _ in the name of the module
section == "MODINFO" && $1 == "filename:" {
  file = $0; sub(/^filename:[ \t]*/, "", file)
  name = file; sub(/^.*\//, "", name); sub(/\.ko(\.[a-z0-9]+)?$/, "", name); gsub(/-/, "_", name)
  files[name] = file
  next
}
section == "MODINFO" && $1 == "version:" && !(name in fileVersion) {
  fileVersion[name] = $0; sub(/^version:[ \t]*/, "", fileVersion[name])
  next
}
section == "MODINFO" && $1 == "description:" && !(name in description) {
  description[name] = $0; sub(/^description:[ \t]*/, "", description[name])
  next
}

# nvidia 111591424 109 nvidia_modeset,nvidia_uvm, Live 0x0000000000000000 (POE)
section == "MODULES" && NF >= 6 && $2 ~ /^[0-9]+$/ {
  # [permanent] is not a module, but says that this one cannot be unloaded
  usedBy = $4 == "-" ? "" : $4; gsub(/\[[a-z]+\]/, "", usedBy); sub(/,+$/, "", usedBy)
  taint = NF > 6 ? $7 : ""; gsub(/[()]/, "", taint)
  print $1, version[$1], fileVersion[$1], $2, usedBy, taint, description[$1], files[$1]
}

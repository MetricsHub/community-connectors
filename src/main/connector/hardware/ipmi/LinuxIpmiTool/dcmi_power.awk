# Jawk uses Java regexes. Accept a real zero and reject incomplete readings.
/^[ \t]*Instantaneous power reading[ \t]*:/ {
    watts = substr($0, index($0, ":") + 1)
    sub(/^[ \t]+/, "", watts)
    if (watts !~ /^[0-9]+([.][0-9]+)?[ \t]+[Ww]atts[ \t\r]*$/) {
        watts = ""
    } else {
        sub(/[ \t]+[Ww]atts[ \t\r]*$/, "", watts)
    }
}
/^[ \t]*Power reading state is[ \t]*:/ {
    if (tolower($0) !~ /:[ \t]*activated[ \t\r]*$/) inactive = 1
}
END {
    if (!inactive && length(watts)) printf "%s", watts
}

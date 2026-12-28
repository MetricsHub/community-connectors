{
    # Direct temperature line used by some devices.
    if ($0 ~ /Current Drive Temperature: *[0-9]+ C$/)
    {
        print $4
        done = 1
        exit;
    }

    # NVMe drive.
    if ($0 ~ /^Temperature: *-?[0-9]+ Celsius/)
    {
        print $2
        done = 1
        exit;
    }

    # SMART attribute 194 raw value fallback.
    if ($1 == "194" && $10 ~ /[0-9]+/)
    {
      print $10
      done = 1
      exit;
    }

    # SMART attribute 190 raw value, for a disk without 194 (discovery accepts both).
    if ($1 == "190" && $10 ~ /[0-9]+/)
    {
      airflowTemperature = $10
    }
}

# END also runs after exit: print 190 only when nothing was printed
END {
    if (!done && airflowTemperature != "")
    {
      print airflowTemperature
    }
}

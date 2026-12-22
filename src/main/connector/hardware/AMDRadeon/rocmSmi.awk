BEGIN {
    FS = ",";
}
# The columns depend on the card and on the ROCm version: remember the position of each one from the header
$1 == "device" {
  delete column
  for (i = 1; i <= NF; i++) column[$i] = i
  next
}
function cell(name) {
  return ((name in column) && $column[name] !~ /^N\/A/) ? $column[name] : ""
}
# ROCm 6.2 renamed a few columns
function either(name, newName) {
  return cell(name) != "" ? cell(name) : cell(newName)
}
# Per-card lines: card0, card1,
$1 ~ /^card[0-9]+$/ {
  # GPU core clock ("fclk clock speed:" is the data fabric clock)
  sclkClockSpeed = cell("sclk clock speed:")
  gsub(/[() ]|M[hH][zZ]/, "", sclkClockSpeed)
  memBw = cell("Avg. Memory Bandwidth")
  # Output: the same columns as in AMDRadeon.yaml
  print $1, either("Card model", "Card Model"), either("Card vendor", "Card Vendor"), cell("Serial Number"), cell("Temperature (Sensor edge) (C)"), cell("Temperature (Sensor junction) (C)"), cell("Temperature (Sensor memory) (C)"), cell("GPU use (%)"), either("Average Graphics Package Power (W)", "Current Socket Graphics Package Power (W)"), cell("Max Graphics Package Power (W)"), cell("Voltage (mV)"), cell("Accumulated Energy (uJ)"), (memBw == "" ? "" : memBw / 1000000000), cell("Performance Level"), sclkClockSpeed
}

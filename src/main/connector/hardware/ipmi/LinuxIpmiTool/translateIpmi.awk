# Normalize and merge IPMI FRU and SDR records into a stable, semicolon-separated
# format for downstream hardware monitoring.
#
# - Correlates SDR sensors with FRU inventory data
# - Normalizes heterogeneous IPMI outputs into fixed column layouts
# - Ensures Chassis FRU is emitted first (required by interpret_sensors.awk)
# - Emits numeric sensors immediately; buffers discrete sensors until FRU mapping
#
# Notes:
# - Fan thresholds are often not numerically readable via IPMI; empty threshold
#   columns are expected on some platforms.
# - Several helper functions intentionally set global variables (AWK style).
#
# Sensor types:
# - Threshold sensors (Temperature, Fan, Voltage, etc.) expose numeric readings
#   and optional warning/critical limits; they are emitted immediately.
# - Discrete sensors expose state changes only (no numeric value); states are
#   normalized (asserted/deasserted) and emitted once FRU mapping is available.

BEGIN {
  # The cells of a record (one ipmitool line each) are joined with SUBSEP, a character no value holds:
  # a ";" inside a value stays in it
  OFS=SUBSEP
  chassis_fru_id = -1
  fru_count = 0
  fru_flushed = 0
}

# --- basics ---
function trim(text){
  sub(/^[ \t\r\n]+/,"",text)
  sub(/[ \t\r\n]+$/,"",text)
  return text
}
function is_number(text){
  return (text ~ /^[-+]?[0-9]+(\.[0-9]+)?$/)
}

# --- hex helpers ---
function normalize_hex(text){
  text=trim(text)
  sub(/^0x/,"",text)
  gsub(/[^0-9a-fA-F]/,"",text)
  return tolower(text)
}

function hex_to_decimal(hex_text,    clean_hex,position,char,digit,decimal_value){
  clean_hex=normalize_hex(hex_text)
  decimal_value=0
  for(position=1; position<=length(clean_hex); position++){
    char=substr(clean_hex,position,1)
    if(char>="0" && char<="9") digit=char+0
    else digit=9+index("abcdef",tolower(char))
    decimal_value = decimal_value*16 + digit
  }
  return decimal_value
}

# --- filtering (discrete devices) ---
# The entity types that Ipmi-header monitors, plus System Board, System Chassis and BIOS, whose states
# interpret_sensors.awk adds to the enclosure status
function is_kept_discrete_type(entity_type){
  return (entity_type=="External Environment" || \
          entity_type=="Processor" || \
          entity_type=="Power Unit" || \
          entity_type=="System Management Software" || \
          entity_type=="Power Supply" || \
          entity_type=="Disk Drive Bay" || \
          entity_type=="Disk or Disk Bay" || \
          entity_type=="Add-in Card" || \
          entity_type=="Memory Module" || \
          entity_type=="Memory Device" || \
          entity_type=="Battery" || \
          entity_type=="Processing Blade" || \
          entity_type=="Fan Device" || \
          entity_type=="System Board" || \
          entity_type=="System Chassis" || \
          entity_type=="BIOS")
}

# Extract value after "Label : " until the end of its line (the next SUBSEP), no split/capture groups
# Extract value for an exact label (matches start of a logical line: beginning or after SUBSEP)
# Example match: "<SUBSEP>Board Mfg   : FUJITSU<SUBSEP>" but NOT "<SUBSEP>Board Mfg Date : Mon May ...<SUBSEP>"
function get_field_value(record_text, label_text,    re, segment, line_end){
  re = "(^|" SUBSEP ")[ \t]*" label_text "[ \t]*:[ \t]*"
  if (!match(record_text, re)) return ""
  segment = substr(record_text, RSTART + RLENGTH)
  line_end = index(segment, SUBSEP)
  if (line_end) segment = substr(segment, 1, line_end - 1)
  return trim(segment)
}

# A voltage threshold in mV, empty when it is not defined (0 is not a threshold)
function get_millivolts(record_text, label_text,    volts){
  volts=get_field_value(record_text,label_text)
  return (is_number(volts) && volts+0!=0) ? volts*1000 : ""
}

function strip_record_prefix(line){ sub("^[A-Z]+" SUBSEP, "", line); return line }

function extract_fru_id(record_text,    description_text,id_token){
  description_text=get_field_value(record_text,"FRU Device Description")
  if(description_text=="" || !match(description_text,/\(ID[ \t]*[0-9]+\)/)) return -1
  id_token=substr(description_text,RSTART,RLENGTH)
  gsub(/[^0-9]/,"",id_token)
  return id_token+0
}

# Return FRU "name" from "FRU Device Description", without "(ID n)"
# e.g. "Chassis (ID 2)" -> "Chassis"
function extract_fru_desc_name(record_text,    desc){
  desc = get_field_value(record_text, "FRU Device Description")
  if (desc == "") return ""
  sub(/[ \t]*\([ \t]*ID[ \t]*[0-9]+[ \t]*\)[ \t]*$/, "", desc)
  return trim(desc)
}

function extract_sensor_hex_id(record_text,    sensor_id_text,open_paren,hex_part){
  sensor_id_text=get_field_value(record_text,"Sensor ID")
  if(sensor_id_text=="") return ""
  open_paren=index(sensor_id_text,"(")
  if(!open_paren) return ""
  hex_part=substr(sensor_id_text,open_paren+1)
  sub(/\).*/,"",hex_part)
  return normalize_hex(hex_part)
}

function extract_sensor_name(record_text,    sensor_id_text,open_paren){
  sensor_id_text=get_field_value(record_text,"Sensor ID")
  if(sensor_id_text=="") return ""
  open_paren=index(sensor_id_text,"(")
  if(open_paren) sensor_id_text=substr(sensor_id_text,1,open_paren-1)
  return trim(sensor_id_text)
}

# Parse Entity ID into globals:
# entity_address "X.Y", entity_instance "Y", entity_type_name "Type" (supports nested "(0xE0)")
function parse_entity_info(record_text,    entity_text,address_only,open_paren,close_paren,scan_pos){
  entity_address=""; entity_instance=""; entity_type_name=""
  entity_text=get_field_value(record_text,"Entity ID")
  if(entity_text=="") return

  address_only=entity_text
  sub(/[ \t].*$/,"",address_only)
  entity_address=trim(address_only)

  entity_type_name=""
  open_paren=index(entity_text,"(")
  close_paren=0
  for(scan_pos=length(entity_text); scan_pos>=1; scan_pos--){
    if(substr(entity_text,scan_pos,1)==")"){ close_paren=scan_pos; break }
  }
  if(open_paren && close_paren && close_paren>open_paren){
    entity_type_name=trim(substr(entity_text,open_paren+1,close_paren-open_paren-1))
  }

  entity_instance=entity_address
  sub(/^[^.]*\./,"",entity_instance)
  if(entity_instance==entity_address) entity_instance="0"
}

# Only the current States Asserted field and its bracketed continuation
# lines describe live faults. Event history and enable masks can occur
# on either side of it. Ignore brackets in the sensor name as well.
function collect_asserted_states(    col,line,active,open_pos,close_pos,state_text,states_out){
  dedupe_stamp++
  for(col=2; col<=NF; col++){
    line=trim($col)
    if(line ~ /^States Asserted[ \t]*:/){
      active=1
      sub(/^States Asserted[ \t]*:[ \t]*/, "", line)
    } else if(!active) continue
    else if(line !~ /^\[/) break

    while((open_pos=index(line,"["))>0){
      line=substr(line,open_pos+1)
      close_pos=index(line,"]")
      if(!close_pos) break
      state_text=trim(substr(line,1,close_pos-1))
      if(state_text!="" && seen_state_stamp[state_text]!=dedupe_stamp){
        seen_state_stamp[state_text]=dedupe_stamp
        states_out = states_out (states_out=="" ? "" : "\n") state_text
      }
      line=substr(line,close_pos+1)
    }
  }
  return states_out
}

function build_oem_specific_status(record_text, sensor_name,    asserted_text,hex_text,value){
  asserted_text=get_field_value(record_text,"States Asserted")
  if(asserted_text ~ /^0x[0-9A-Fa-f]+[ \t]+OEM Specific/){
    hex_text=asserted_text
    sub(/[ \t]+OEM Specific.*$/,"",hex_text)
    value=hex_to_decimal(hex_text)
    if(value < 32768) value += 32768
    return sensor_name "=0x" sprintf("%04x",value)
  }
  return ""
}

# Print and cleanup a discrete device once FRU mapping is known
function emit_device_for_entity(entity_key,    device_key,fru_id,vendor,model,serial,device_status,device_name,device_id){
  device_key = device_type_by_entity[entity_key] SUBSEP device_instance_by_entity[entity_key]
  if(!(device_key in device_status_by_key)) return

  # Suppress empty slots, but never drop a second state on the same entity.
  if(device_status_by_key[device_key] ~ /^[^|]*=Device Absent$/){
    delete device_status_by_key[device_key]
    delete device_type_by_entity[entity_key]
    delete device_instance_by_entity[entity_key]
    delete device_key_by_entity[entity_key]
    return
  }

  fru_id = entity_to_logical_fru_id[entity_key] + 0
  vendor=model=serial=""
  if(fru_id!=0){
    vendor=fru_vendor_by_id[fru_id]
    model =fru_model_by_id[fru_id]
    serial=fru_serial_by_id[fru_id]
  }

  device_status = device_status_by_key[device_key]
  gsub(/=State Asserted/,"=1",device_status)
  gsub(/=State Deasserted/,"=0",device_status)
  gsub(/=Asserted/,"=1",device_status)
  gsub(/=Deasserted/,"=0",device_status)

  device_name = device_type_by_entity[entity_key] " " device_instance_by_entity[entity_key]
  device_id = device_instance_by_entity[entity_key]
  # The instance alone is not unique: a disk bay and a drive bay, a memory module and a memory device, or a fan device
  # and a fan sensor can have the same number
  if(device_name ~ /^(Disk or Disk Bay|Memory Module|Memory Device|Fan Device) /){
    device_id = device_name
    sub(/^Disk or Disk /,"",device_id)
  }

  if(device_name ~ /^Disk (Drive Bay|or Disk Bay) / && fru_id>0 && fru_id in fru_capacity){
    print device_type_by_entity[entity_key], device_id, device_name, vendor, model, serial, device_status, fru_capacity[fru_id]
  } else {
    print device_type_by_entity[entity_key], device_id, device_name, vendor, model, serial, device_status
  }

  delete device_status_by_key[device_key]
  delete device_type_by_entity[entity_key]
  delete device_instance_by_entity[entity_key]
  delete device_key_by_entity[entity_key]
}

# Flush buffered FRUs, ensuring Chassis is first (so interpret_sensors.awk picks the right one)
function print_fru_line(id,    fru_cells){
  split(fru_line_by_id[id], fru_cells, OFS)
  print fru_cells[1], fru_cells[2], fru_cells[3], fru_cells[4]
}

function flush_fru_lines(    i,id){
  if (fru_flushed) return
  fru_flushed = 1

  if (chassis_fru_id in fru_line_by_id) {
    print_fru_line(chassis_fru_id)
  }

  for (i = 1; i <= fru_count; i++) {
    id = fru_ids[i]
    if (id == chassis_fru_id) continue
    if (id in fru_line_by_id) print_fru_line(id)
  }
}

# --- main ---
{
  # The record text is the cells joined with OFS: assigning a field rebuilds $0 with it
  $1=$1
  record_type=$1
  record_text=strip_record_prefix($0)

  # ---- Chassis status line (chassis_status.awk): already in the final format ----
  if(record_type=="Chassis"){ print $1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13; next }

  # ---- FRU ----
  if(record_type=="FRU"){
    if(record_text ~ /^Unknown FRU header version/) next

    fru_id=extract_fru_id(record_text)
    if(fru_id<0) next

    product_mfg   = get_field_value(record_text,"Product Manufacturer")
    product_name  = get_field_value(record_text,"Product Name")
    product_serial= get_field_value(record_text,"Product Serial")

    board_mfg     = get_field_value(record_text,"Board Mfg")
    board_product = get_field_value(record_text,"Board Product")
    board_serial  = get_field_value(record_text,"Board Serial")

    vendor=trim(product_mfg); model=trim(product_name); serial=trim(product_serial)
    if(vendor=="" && model=="" && serial==""){
      vendor=trim(board_mfg); model=trim(board_product); serial=trim(board_serial)
    }

    fru_vendor_by_id[fru_id]=vendor
    fru_model_by_id[fru_id]=model
    fru_serial_by_id[fru_id]=serial

    # Buffer FRU output so we can print Chassis first
    if (vendor != "") {
      fru_line_by_id[fru_id] = "FRU" OFS vendor OFS model OFS serial
      fru_ids[++fru_count] = fru_id
    }

    desc_name = extract_fru_desc_name(record_text)
    if (tolower(desc_name) == "chassis") {
      chassis_fru_id = fru_id
    }

    next
  }

  # The FRU command can provide byte capacities. Only the logical FRU
  # mapping identifies the corresponding bay, never its position in a list.
  if(record_type=="@DISK" && $2 ~ /^fru-[0-9]+$/ && $3 ~ /^[0-9]+$/ && $3+0>0){
    fru_capacity[substr($2,5)+0]=$3
    next
  }

  # The formatter may emit @RAM and @DISK before the last FRU.
  # Only the first SDR marks the end of the inventory.
  if(record_type!="SDR") next
  if (!fru_flushed) flush_fru_lines()

  # ---- Mapping (Device ID -> Logical FRU) ----
  if(get_field_value(record_text,"Device ID")!=""){
    parse_entity_info(record_text)

    logical_fru_text=get_field_value(record_text,"Logical FRU Device")
    gsub(/[ \t]/,"",logical_fru_text)
    sub(/h$/,"",logical_fru_text)
    logical_fru_text=normalize_hex(logical_fru_text)

    if(entity_address!="" && logical_fru_text!=""){
      entity_to_logical_fru_id[entity_address]=hex_to_decimal(logical_fru_text)
    }

    # Later SDR records may still add faults to this entity. Emit once in END.
    next
  }

  # Must have Sensor ID + Entity ID
  if(get_field_value(record_text,"Sensor ID")=="" || get_field_value(record_text,"Entity ID")=="") next

  reading_text=get_field_value(record_text,"Sensor Reading")
  # Discrete sensors may omit Sensor Reading altogether. An explicit
  # unavailable reading must not be interpreted as a live measurement.
  if(tolower(reading_text) ~ /^(no reading|not reading|disabled|unavailable|not available)([ \t]|$)/) next

  # ---- Discrete device list ----
  if(index(record_text,"States Asserted")){
    parse_entity_info(record_text)
    if(is_kept_discrete_type(entity_type_name)){
      sensor_name=extract_sensor_name(record_text)

      status_text=build_oem_specific_status(record_text,sensor_name)
      if(status_text==""){
        raw_states=collect_asserted_states()
        # Auxiliary power meters often expose only a presence flag. Keep
        # the historical exclusion for those, never for a reported fault.
        if(raw_states=="Present" && !index(record_text,"Assertions Enabled") && \
           get_field_value(record_text,"States Asserted")=="Entity Presence") raw_states=""
        status_text=""
        if(raw_states!=""){
          state_count=split(raw_states,state_lines,"\n")
          for(state_index=1; state_index<=state_count; state_index++){
            if(state_lines[state_index]!=""){
              status_text = status_text (status_text=="" ? "" : "|") sensor_name "=" state_lines[state_index]
            }
          }
        }
      }

      if(status_text!=""){
        entity_key=entity_address
        device_key=entity_type_name SUBSEP entity_instance

        device_key_by_entity[entity_key]=device_key
        device_type_by_entity[entity_key]=entity_type_name
        device_instance_by_entity[entity_key]=entity_instance

        if(!(device_key in device_status_by_key)) device_status_by_key[device_key]=status_text
        else device_status_by_key[device_key]=device_status_by_key[device_key] "|" status_text
      }
    }
  }


  # ---- Numeric sensors (emit now) ----
  if(reading_text=="") next
  sensor_hex_id=extract_sensor_hex_id(record_text)
  if(sensor_hex_id=="") next

  sensor_name=extract_sensor_name(record_text)
  parse_entity_info(record_text)
  device_location=entity_type_name " " entity_instance

  if(reading_text ~ /[0-9]%$/) sub(/%$/, " %", reading_text)
  numeric_value=reading_text
  sub(/[ \t].*$/,"",numeric_value)
  if(!is_number(numeric_value)) next

  unit_text=reading_text
  if(match(unit_text,/\)[ \t]*/)) unit_text=substr(unit_text,RSTART+RLENGTH)
  else sub(/^[^ \t]+[ \t]*/,"",unit_text)
  unit_text=trim(unit_text)

  if(unit_text=="degrees C"){
    threshold_low = get_field_value(record_text,"Upper non-critical")
    threshold_high= get_field_value(record_text,"Upper critical")
    if(!is_number(threshold_high)) threshold_high=get_field_value(record_text,"Upper non-recoverable")
    if(!is_number(threshold_low)) threshold_low=""
    if(!is_number(threshold_high)) threshold_high=""
    print "Temperature", sensor_hex_id, sensor_name, device_location, numeric_value, threshold_low, threshold_high
  }
  else if(unit_text=="RPM"){
    threshold_low = get_field_value(record_text,"Lower non-critical")
    threshold_high= get_field_value(record_text,"Lower critical")
    if(!is_number(threshold_high)) threshold_high=get_field_value(record_text,"Lower non-recoverable")
    if(!is_number(threshold_low)) threshold_low=""
    if(!is_number(threshold_high)) threshold_high=""
    print "Fan", sensor_hex_id, sensor_name, device_location, numeric_value, threshold_low, threshold_high
  }
  else if(tolower(unit_text)=="percent" || unit_text=="%"){
    # A percent unit also occurs on non-fan sensors (SEL, I2C error rates).
    fan_type=get_field_value(record_text,"Sensor Type [(]Discrete[)]")
    if(fan_type=="") fan_type=get_field_value(record_text,"Sensor Type [(]Threshold[)]")
    if(tolower(fan_type) !~ /^fan([ \t(]|$)/ && entity_type_name!="Fan Device") next
    if(numeric_value+0<0 || numeric_value+0>100) next
    # Prefer the measured speed when a second PWM duty sensor shares this fan.
    print "Fan Ratio", sensor_hex_id, sensor_name, device_location, numeric_value/100
  }
  else if(unit_text=="Volts"){
    lower_critical=get_millivolts(record_text,"Lower critical")
    if(lower_critical=="") lower_critical=get_millivolts(record_text,"Lower non-recoverable")
    upper_critical=get_millivolts(record_text,"Upper critical")
    if(upper_critical=="") upper_critical=get_millivolts(record_text,"Upper non-recoverable")

    print "Voltage", sensor_hex_id, sensor_name, device_location, numeric_value*1000, get_millivolts(record_text,"Lower non-critical"), lower_critical, get_millivolts(record_text,"Upper non-critical"), upper_critical
  }
  else if(unit_text=="Amps"){
    print "Current", sensor_hex_id, sensor_name, device_location, numeric_value
  }
  else if(unit_text=="Watts"){
    print "PowerConsumption", sensor_hex_id, sensor_name, device_location, numeric_value
  }
}

END{
  # If input had only FRU records, still flush them
  if (!fru_flushed) flush_fru_lines()

  # A single row per entity, with all current states and any FRU mapping.
  for(entity_key in device_key_by_entity){
    emit_device_for_entity(entity_key)
  }
}

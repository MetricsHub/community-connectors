The **Generic UPS** connector monitors uninterruptible power supplies of any vendor through SNMP, as long as their network card implements the standard UPS-MIB ([RFC 1628](https://www.rfc-editor.org/rfc/rfc1628.html)). It reports the active alarms, the state of the battery, its charge and remaining runtime, its temperature, and the input, output and bypass voltages.

## What is monitored on the UPS

- **Alarms**: the UPS takes the status of its most serious active alarm, as the table below shows
- **Battery**: normal, low or depleted, with the charge and the estimated runtime
- **Battery temperature**: warning above 35 °C, critical above 45 °C. These limits are set by the connector, not by the UPS
- **Voltages**: each input, output and bypass line, and the battery. A mains failure shows as an input voltage below its limit. The limits, 10% below and above the nominal voltage, only exist for the input and output lines, when the UPS publishes its nominal voltages
- **Power used by the UPS itself**: an estimate, based on the output power and an efficiency of 90%

| Status of the UPS | Active alarms |
| --- | --- |
| Failed | Battery to replace or depleted, output out of tolerance or overloaded, failed charger, fan, fuse or diagnostic test, general fault, lost communication, shutdown imminent, UPS waiting for the power to return, and any alarm that is not in the standard |
| Degraded | Operation on battery or on bypass, low battery, temperature, input or bypass out of tolerance, output or UPS switched off, shutdown pending |
| Good | Battery test in progress, output or UPS switched off as requested, or no alarm |

The load in percent, the frequencies and the currents are not reported. Outlets, environment probes and the individual batteries are not in the standard MIB.

## Which UPS network cards support RFC 1628?

Most UPS need an optional network management card to answer SNMP requests. Look for *RFC 1628*, *UPS-MIB* or *IETF UPS MIB* in its data sheet. For example, the vendors list it for:

- [Eaton Gigabit Network Card](https://www.eaton.com/content/dam/eaton/products/backup-power-ups-surge-it-power-distribution/power-management-software-connectivity/eaton-network-m2-user-guide-693.pdf) (Network-M2)
- [Riello NetMan 204](https://www.riello-ups.com/uploads/file/563/1563/DATNTMX0Y22FREN.pdf)
- [CyberPower RMCARD205](https://www.cyberpowersystems.com/product/ups/hardware/rmcard205/)
- [APC Network Management Card](https://www.se.com/us/en/faqs/FA156048) for single-phase Smart-UPS and Symmetra (`sumx` and `sy` applications), version 5.1.7 or later

MetricsHub Enterprise has a dedicated connector for APC. It takes over when both match.

A UPS that is only connected to a server through USB or a serial cable has no SNMP agent, and is not covered.

## Prepare the network card of the UPS

1. In the web interface of the card, enable SNMP and create a **read-only** community or an SNMP v3 user. Several cards support v1 and v3 but not v2c, such as those of Eaton and CyberPower: configure the same version in MetricsHub. Some cards only accept the addresses that you list: add the one of MetricsHub.
2. Give a name to the UPS in the settings of the card, if you want MetricsHub to display it. It is the name found in the standard MIB (`upsIdentName`).
3. Allow UDP port 161 from MetricsHub to the card.

To check that the card implements the standard MIB (here with SNMP v1):

```bash
snmpwalk -v1 -c <community> <ups> 1.3.6.1.2.1.33
```

Configure the UPS as a resource of its own. If you declare its type, use `oob`: the connector is not selected with another type.

## Limits

The connector does not receive SNMP traps. A power cut shorter than the collect interval may be missed: use the event log of the card to find it.

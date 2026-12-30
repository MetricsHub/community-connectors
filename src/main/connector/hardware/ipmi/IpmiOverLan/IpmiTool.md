The **IPMI Over-Lan** connector monitors the hardware of a server by querying its management card over the network with IPMI (*Intelligent Platform Management Interface*). This card, the *baseboard management controller* or BMC, has a name of its own at each vendor: iDRAC at Dell, iLO at HPE, XCC at Lenovo, ILOM at Oracle. MetricsHub implements the protocol itself: despite the connector ID, `ipmitool` is not needed, and nothing runs on the operating system.

## What is monitored through the BMC

IPMI is a common denominator. The connector reports the sensors that the vendor put in the BMC, which vary from one server to the next:

- **Temperatures, fan speeds and voltages**, with the thresholds set by the vendor, and thermal margins
- **Power supplies**: failure, predicted failure, loss of the AC input
- **Memory modules and processors**: ECC and parity errors, thermal trip, internal errors, configuration errors
- **Disk bays**: drive fault and predicted failure, when the backplane is wired to the BMC
- **Chassis**: power, cooling and drive faults, intrusion, and the matching front panel indicators
- **Batteries, blades** and other devices that have a sensor
- **Power consumption**, if the BMC reports a reading in watts

RAID volumes, storage controllers and network ports are not part of IPMI sensors.

## Prepare IPMI over LAN on the BMC

1. Enable IPMI over LAN. Several vendors ship it disabled, Lenovo (XCC) and Oracle (ILOM) among them. On an iDRAC, run `racadm set iDRAC.IPMILan.Enable 1`. On an HPE iLO, the setting is called **IPMI/DCMI over LAN**.
2. Create a user with the IPMI privilege level **User**, the one that the connector requests. IPMI limits the name to 16 characters and the password to 20. On a Lenovo XCC, IPMI over LAN must also be allowed for this user.
3. Open UDP port 623 from MetricsHub to the BMC.

If you have `ipmitool` on another machine, check the account with the same privilege level:

```bash
ipmitool -I lanplus -H <bmc-address> -U metricshub -L USER sdr elist
```

Then either declare the BMC as a resource of type `oob`, or keep one resource for the server (Linux, Windows or Solaris) and give the address of the BMC in the `hostname` property of its `ipmi` protocol.

## IPMI over LAN, in-band IPMI or Redfish?

- **[Redfish (REST)](../../Redfish/Redfish.md)** reads the same card over HTTPS. Prefer it on recent servers. When both are configured on one resource of type `oob`, Redfish replaces this connector.
- **[Linux IPMI (ipmitool)](../LinuxIpmiTool/LinuxIpmiTool.md)** and **[Windows IPMI (WMI)](../WmiIpmi/WmiIpmi.md)** query the BMC from the operating system, without any access to the management network. They also replace this connector on the same resource.
- The connectors of MetricsHub Enterprise for a specific vendor, such as Dell iDRAC9 or HPE iLO, report more, and take precedence when they recognize the server.

## Limits of IPMI over LAN

- The BMC must support IPMI 2.0 (RMCP+). Cards limited to IPMI 1.5 are not supported.
- By design, IPMI 2.0 lets anyone who reaches the BMC obtain a password hash and attack it offline ([CVE-2013-4786](https://nvd.nist.gov/vuln/detail/CVE-2013-4786)). Keep the BMC on an isolated management network and use a long password that serves nothing else.

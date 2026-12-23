The **libvirt (virsh)** connector monitors the virtual machines of a Linux hypervisor managed by [libvirt](https://libvirt.org/), typically KVM/QEMU or Xen. It runs the `virsh` command on the host, over SSH or locally, and reports the state of every virtual machine (a *domain*, in the terms of libvirt), including those that are shut off.

## What is monitored for each libvirt domain

- **State**: on, suspended or off
- **Virtual CPUs**: the number assigned to the domain
- **Power consumption**: an estimate for each running domain, when the hardware of the hypervisor is monitored on the same resource

| State shown by `virsh` | Reported as |
| --- | --- |
| `running`, `idle`, `in shutdown` | On |
| `paused`, `pmsuspended` | Suspended |
| `shut off`, `crashed` and any other state | Off |

A crashed domain is therefore not told apart from one that was shut down.

The connector does not report the CPU, memory, disk or network usage of the domains, nor the state of the storage pools and virtual networks of libvirt. For the host itself, add [Linux System](../../system/Linux/Linux.md).

## Which hypervisors are supported?

The Linux hosts where libvirt runs and `virsh` is installed. `virsh` connects to one hypervisor, the default one of the account: a host that runs both KVM and LXC under libvirt only shows the domains of one of them. Virtual machines started with QEMU directly, without libvirt, are not visible.

## Give the account access to the system instance

The connector runs `virsh list` and `virsh dominfo`, without `sudo` and without a connection URI. The account decides what they show:

- **root** connects to the system instance (`qemu:///system` on a KVM host), where servers normally run their virtual machines.
- **Any other account** connects by default to its own *session* instance, which is usually empty.

To monitor KVM with a dedicated account:

1. Add it to the `libvirt` group, which has access to the system instance on Red Hat Enterprise Linux and Debian, among others. This group can manage the virtual machines, not only read their state.
2. Make the system instance its default, with the line `uri_default = "qemu:///system"` in `~/.config/libvirt/libvirt.conf`.

Then log in with this account and check that the virtual machines are listed:

```bash
virsh list --all
```

## When the list is empty or incomplete

- **Connector active, no virtual machine**: `virsh list` answers with its header even when it sees no domain. The account is most likely connected to its session instance.
- **Number of CPUs and state missing for one domain**: `virsh dominfo` failed for this domain. The connector then reports nothing, rather than a VM that is off. Run the command by hand to read the error.

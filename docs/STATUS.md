# ORBIS project status

Last updated: 2026-12-12

## Current milestone

**M0 — Foundation and isolation**

Current sub-step: **M0.1 / M0.2 — Hyper-V VM provisioned; Ubuntu installer booting.**

The VM has been created on the main Windows PC and the Ubuntu Server 24.04 installer is starting. The guest OS is not yet confirmed installed.

## Host and VM configuration

| Item | Current target / reported state |
|---|---|
| Physical host | Main Windows 11 PC |
| Hypervisor | Hyper-V |
| VM name | Orbis |
| Generation | 2 |
| vCPU | 12 |
| Memory | Dynamic Memory intended: 2 GB minimum, 4 GB startup, 16 GB maximum |
| Memory buffer | 20% |
| Memory priority | 50 |
| Virtual disk | 200 GB dynamically expanding VHDX |
| Disk path | E:\Hyper-V\Orbis\Orbis.vhdx |
| Guest OS | Ubuntu Server 24.04 LTS |
| Nested virtualization | ExposeVirtualizationExtensions was enabled in the provisioning command; guest KVM is unverified |
| Secure Boot | Microsoft UEFI Certificate Authority template |
| Automatic checkpoints | Disabled |
| Automatic start | Disabled |

**Important:** Dynamic Memory settings were supplied as a follow-up PowerShell command. Confirm they were applied with Get-VMMemory before treating them as verified.

## Network adapters

| Adapter | Hyper-V switch | Purpose | State |
|---|---|---|---|
| Provisioning-WAN | Default Switch | Temporary package and image downloads | Attached for installation |
| Management | Orbis-MGMT (Internal) | Host-to-guest administration | Attached |

Planned management addressing:

| Endpoint | Address |
|---|---|
| Windows host vEthernet (Orbis-MGMT) | 172.31.250.1/24 |
| Ubuntu guest | 172.31.250.2/24 |
| Default gateway on management interface | None |
| DNS on management interface | None required for the initial static management link |

The guest address is **planned, not configured**. Identify the guest interfaces by MAC address before applying Netplan; do not assume interface naming or adapter order.

## Confirmed vs unconfirmed

### Done / reported

- [x] ORBIS GitHub repository created: Nemeth-Tamas/ORBIS.
- [x] Hyper-V VM creation script executed and VM is booting the Ubuntu installer.
- [x] VM configured with 12 virtual processors.
- [x] Dynamically expanding 200 GB VHDX created on E:.
- [x] Temporary Default Switch adapter attached.
- [x] Internal Orbis-MGMT switch and VM management adapter created.
- [x] Nested virtualization exposure requested in the Hyper-V VM configuration.

### Not yet verified

- [ ] Ubuntu Server installation completed.
- [ ] Dynamic Memory values confirmed in Hyper-V and functioning in the guest.
- [ ] SSH service installed and reachable from Windows.
- [ ] Static guest management address configured and reachable.
- [ ] Guest has no forwarding between provisioning and management interfaces.
- [ ] /dev/kvm exists and nested KVM acceleration works.
- [ ] Docker Engine installed.
- [ ] Containerlab installed.
- [ ] Containerlab can deploy a minimal topology.
- [ ] Provisioning-WAN disconnected after bootstrap.
- [ ] IPv4 and IPv6 isolation acceptance tests passed.

## Immediate next actions

1. Finish the Ubuntu Server 24.04 installation:
   - English language.
   - Ubuntu Server, minimized installation is fine.
   - DHCP on the temporary Provisioning-WAN adapter.
   - Install OpenSSH server.
   - Do not install optional featured snaps.
   - Use the entire virtual disk.
2. On Windows, verify VM and memory settings:

   ~~~powershell
   Get-VM -Name Orbis | Format-List Name, State, Generation, ProcessorCount
   Get-VMMemory -VMName Orbis | Format-List DynamicMemoryEnabled, Startup, Minimum, Maximum, Buffer, Priority
   Get-VMNetworkAdapter -VMName Orbis | Format-Table Name, SwitchName, MacAddress, Status
   ~~~

3. In Ubuntu, collect the initial guest facts:

   ~~~bash
   hostnamectl
   ip -br link
   ip -br address
   ip route
   ip -6 route
   lscpu
   free -h
   lsblk
   ls -l /dev/kvm
   systemctl status ssh --no-pager
   ~~~

4. Match guest interfaces to the Hyper-V MAC addresses, then configure the management interface as 172.31.250.2/24 with no gateway.
5. Verify SSH from Windows to 172.31.250.2.
6. Verify nested KVM. If unavailable, continue with FRR/Linux-container milestones; do not let CHR block the project.
7. Install Docker and Containerlab, then deploy the first minimal topology.
8. Before normal experiments, disconnect Provisioning-WAN and run explicit IPv4 and IPv6 egress-isolation tests.

## Decisions still open

- Confirm actual Ubuntu installer image filename and exact point release.
- Confirm whether Dynamic Memory was applied after VM creation.
- Confirm whether the guest exposes working KVM acceleration.
- Confirm Docker/Containerlab versions before pinning them in the project lock files.
- Decide whether the Containerlab management network needs a custom, non-egress configuration after inspecting the default behavior.

## Session handover

**Next chat should start here:** complete the Ubuntu installer, then verify Hyper-V memory and adapter settings and collect the guest fact commands above. Do not start building the ISP topology until the management path and isolation boundary are understood.

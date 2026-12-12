# ORBIS project status

Last updated: 2026-12-12

## Current milestone

**M0 — Foundation and isolation: In progress**

Current sub-step: **M0.4 — Verify Hyper-V Dynamic Memory and establish the guest resource baseline.**

Ubuntu Server is installed. The permanent management network is configured and Windows-to-Ubuntu SSH over the internal Hyper-V switch has been tested successfully. The temporary Default Switch connection remains attached for package downloads.

## Host and VM configuration

| Item | Current target / reported state |
|---|---|
| Physical host | Main Windows 11 PC |
| Hypervisor | Hyper-V |
| VM name | Orbis |
| Generation | 2 |
| vCPU | 12 visible to guest |
| Memory | Guest initially reported approximately 3.8 GiB; current Hyper-V allocation and ballooning still need host-side verification |
| Dynamic Memory | Intended: enabled, 2 GB minimum, 4 GB startup, 16 GB maximum; verify with Get-VMMemory |
| Memory buffer | 20% intended |
| Memory priority | 50 intended |
| Virtual disk | 200 GB dynamically expanding VHDX |
| Disk path | E:\\Hyper-V\\Orbis\\Orbis.vhdx |
| Guest OS | Ubuntu Server 24.04.5 LTS |
| Kernel | Linux 6.8.0-155-generic |
| Architecture | x86-64 |
| Hyper-V CPU model | AMD Ryzen 9 7900X exposed to guest; 12 vCPUs |
| Nested virtualization | AMD-V/SVM flags exposed and /dev/kvm device node exists; actual KVM acceleration still unverified |
| Secure Boot | Microsoft UEFI Certificate Authority template |
| Automatic checkpoints | Disabled |
| Automatic start | Disabled |

The guest's /dev/kvm device node and exposed virtualization flags are encouraging, but do not alone prove that nested KVM acceleration works. A QEMU/KVM test remains outstanding.

## Network adapters and addressing

Guest interface mapping was confirmed by matching MAC addresses against Hyper-V:

| Guest interface | MAC address | Hyper-V adapter | Switch | Current address |
|---|---|---|---|---|
| eth0 | 00:15:5d:01:02:0c | Provisioning-WAN | Default Switch | DHCP, currently 172.30.222.89/20 |
| eth1 | 00:15:5d:01:02:0d | Management | Orbis-MGMT (Internal) | Static 172.31.250.2/24 |
| lo | — | — | — | 127.0.0.1/8, ::1/128 |

### Management network — verified

| Endpoint | Address | Result |
|---|---|---|
| Windows host vEthernet (Orbis-MGMT) | 172.31.250.1/24 | Preferred |
| Ubuntu eth1 | 172.31.250.2/24 | UP |
| Default gateway on eth1 | None | Confirmed |
| DNS on eth1 | None configured | Intended |

Ubuntu routing table observed after configuration:

- Default route: 172.30.208.1 via eth0 (temporary provisioning connection).
- Connected provisioning subnet: 172.30.208.0/20 via eth0.
- Connected management subnet: 172.31.250.0/24 via eth1.
- No default route is configured through eth1.

Connectivity checks:

- Ubuntu ping to 172.31.250.1: 3/3 replies, 0% packet loss.
- Windows Test-NetConnection to 172.31.250.2 TCP/22: TcpTestSucceeded=True, using source 172.31.250.1 and interface vEthernet (Orbis-MGMT).
- Windows SSH login to notmikee@172.31.250.2: successful.

The management path is independent of the Default Switch adapter. The Default Switch remains attached for temporary Internet access; it has not yet been disconnected.

## SSH

- OpenSSH is installed and reachable through both the temporary provisioning path and the permanent management path.
- /etc/ssh/sshd_config.d/00-orbis.conf sets MaxAuthTries 20.
- sshd -t passed, SSH was reloaded, and sshd -T returned maxauthtries 20.
- Windows SSH login over Orbis-MGMT was successful.
- Do not weaken unrelated SSH settings or enable root login as part of this change.

## Confirmed vs unconfirmed

### Done / reported

- [x] ORBIS GitHub repository created: Nemeth-Tamas/ORBIS.
- [x] Hyper-V VM created on the main Windows PC.
- [x] VM configured with 12 virtual processors; guest sees 12.
- [x] Dynamically expanding 200 GB VHDX created on E:.
- [x] Ubuntu Server 24.04.5 LTS installed and booted.
- [x] Guest hostname is orbis.
- [x] Guest sees AMD-V/SVM virtualization flags.
- [x] /dev/kvm character device node exists.
- [x] Temporary Default Switch interface has DHCP connectivity.
- [x] SSH access through the Default Switch works.
- [x] SSH MaxAuthTries 20 configured and verified.
- [x] Guest NICs matched to Hyper-V adapters by MAC.
- [x] Windows host Orbis-MGMT interface configured as 172.31.250.1/24.
- [x] Ubuntu eth1 configured as 172.31.250.2/24 using a separate Netplan drop-in.
- [x] Ubuntu eth1 has no default gateway.
- [x] Ubuntu-to-Windows management ping passed (3/3).
- [x] Windows TCP/22 test to 172.31.250.2 passed over Orbis-MGMT.
- [x] Windows SSH login to notmikee@172.31.250.2 succeeded.
- [x] Management SSH path works while Provisioning-WAN remains attached.

### Not yet verified

- [ ] Hyper-V Dynamic Memory settings confirmed with Get-VMMemory.
- [ ] Dynamic Memory ballooning behavior confirmed in Ubuntu.
- [ ] Guest has no forwarding between provisioning and management interfaces.
- [ ] /dev/kvm is usable and QEMU/KVM acceleration actually works.
- [ ] Docker Engine installed.
- [ ] Containerlab installed and version pinned.
- [ ] Containerlab can deploy a minimal topology.
- [ ] Provisioning-WAN disconnected after bootstrap.
- [ ] IPv4 and IPv6 isolation acceptance tests passed.

## Immediate next actions

### 1. Verify Hyper-V Dynamic Memory from elevated Windows PowerShell

~~~powershell
Get-VM -Name Orbis | Format-List Name, State, Generation, ProcessorCount
Get-VMMemory -VMName Orbis | Format-List DynamicMemoryEnabled, Startup, Minimum, Maximum, Buffer, Priority
~~~

Expected target:
- DynamicMemoryEnabled: True
- Startup: 4 GB
- Minimum: 2 GB
- Maximum: 16 GB
- Buffer: 20
- Priority: 50

If values differ, inspect current state before changing them. Do not change memory while the VM is running unless Hyper-V explicitly supports the requested operation.

### 2. Verify nested KVM acceleration

- Inspect /dev/kvm ownership and permissions.
- Install a minimal QEMU test package if required.
- Run a small QEMU test explicitly using KVM acceleration.
- Record the exact command and result.
- If KVM is unavailable, continue with FRR/Linux-container milestones; do not let CHR block the project.

### 3. Establish guest resource baseline

Record free -h, swapon --show, df -h /, nproc, and Hyper-V memory values. Later compare idle and loaded memory behavior to determine realistic topology size.

### 4. Install the lab runtime

- Apply Ubuntu security and package updates.
- Install Docker Engine from its official repository.
- Install and pin Containerlab.
- Record exact versions and image references.
- Deploy a minimal topology before adding ISP infrastructure.

### 5. Prove isolation

Before normal experiments:
- Disconnect Provisioning-WAN only after required packages and images are available.
- Confirm the management interface has no default route.
- Confirm no forwarding between management and provisioning interfaces.
- Verify simulated nodes cannot reach public IPv4 or IPv6 destinations.
- Verify DNS does not silently fall back to public resolvers.
- Confirm Windows-to-Orbis management SSH still works after Provisioning-WAN is disconnected.

## Decisions still open

- Confirm actual Hyper-V Dynamic Memory settings and balloon behavior.
- Confirm actual nested KVM acceleration.
- Confirm Docker/Containerlab versions before pinning them in project lock files.
- Design and test Containerlab's management network so it cannot create unintended egress.

## Session handover

**Next chat should start here:** M0.3 is passed. First inspect Get-VMMemory from elevated Windows PowerShell and verify Dynamic Memory is enabled with the intended 2/4/16 GB limits. Then test real nested KVM acceleration and record the guest resource baseline. Keep Provisioning-WAN attached until package/image provisioning is complete; do not begin the ISP topology until isolation has been tested.

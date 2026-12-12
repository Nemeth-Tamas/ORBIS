# ORBIS project status

Last updated: 2026-12-12

## Current milestone

**M0 — Foundation and isolation: In progress**

Current sub-step: **M0.4 — Establish the guest resource baseline and verify nested virtualization.**

Ubuntu Server is installed and the permanent management network is operational. Windows-to-Ubuntu SSH over the internal Hyper-V switch has been tested successfully. Hyper-V Dynamic Memory is now confirmed enabled with the intended limits. The temporary Default Switch connection remains attached for package and image downloads.

## Host and VM configuration

| Item | Confirmed state |
|---|---|
| Physical host | Main Windows 11 PC |
| Hypervisor | Hyper-V |
| VM name | Orbis |
| State | Running |
| Generation | 2 |
| vCPU | 12 |
| Dynamic Memory | Enabled |
| Startup RAM | 4 GiB (4,294,967,296 bytes) |
| Minimum RAM | 2 GiB (2,147,483,648 bytes) |
| Maximum RAM | 16 GiB (17,179,869,184 bytes) |
| Memory buffer | 20% |
| Memory priority | 50 |
| Virtual disk | 200 GB dynamically expanding VHDX |
| Disk path | E:\\Hyper-V\\Orbis\\Orbis.vhdx |
| Guest OS | Ubuntu Server 24.04.5 LTS |
| Kernel | Linux 6.8.0-155-generic |
| Architecture | x86-64 |
| CPU model exposed to guest | AMD Ryzen 9 7900X |
| Nested virtualization | AMD-V/SVM flags exposed and /dev/kvm device node exists; actual KVM acceleration still unverified |
| Secure Boot | Microsoft UEFI Certificate Authority template |
| Automatic checkpoints | Disabled |
| Automatic start | Disabled |

Dynamic Memory configuration is confirmed from Get-VMMemory. This verifies Hyper-V's configured limits, not yet the guest balloon driver's live response under changing host memory pressure. Ballooning behavior remains an acceptance test.

The guest's /dev/kvm device node and exposed virtualization flags are encouraging, but do not alone prove that nested KVM acceleration works. A QEMU/KVM test remains outstanding.

## Network adapters and addressing

Guest interface mapping was confirmed by matching MAC addresses against Hyper-V:

| Guest interface | MAC address | Hyper-V adapter | Switch | Current address |
|---|---|---|---|---|
| eth0 | 00:15:5d:01:02:0c | Provisioning-WAN | Default Switch | DHCP, currently 172.30.222.89/20 at last report |
| eth1 | 00:15:5d:01:02:0d | Management | Orbis-MGMT (Internal) | Static 172.31.250.2/24 |
| lo | — | — | — | 127.0.0.1/8, ::1/128 |

### Management network — passed

| Endpoint | Address | Result |
|---|---|---|
| Windows host vEthernet (Orbis-MGMT) | 172.31.250.1/24 | Preferred |
| Ubuntu eth1 | 172.31.250.2/24 | UP |
| Default gateway on eth1 | None | Confirmed |
| DNS on eth1 | None configured | Confirmed from intended Netplan config |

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

- OpenSSH is installed and reachable over the permanent management path.
- /etc/ssh/sshd_config.d/00-orbis.conf sets MaxAuthTries 20.
- sshd -t passed, SSH was reloaded, and sshd -T returned maxauthtries 20.
- Windows SSH login over Orbis-MGMT was successful.
- Do not weaken unrelated SSH settings or enable root login as part of this change.

## Confirmed vs unconfirmed

### Done / passed

- [x] ORBIS GitHub repository created: Nemeth-Tamas/ORBIS.
- [x] Hyper-V Generation 2 VM created on the main Windows PC.
- [x] VM configured with 12 virtual processors; guest sees 12.
- [x] Hyper-V Dynamic Memory enabled and verified: 2 GiB minimum, 4 GiB startup, 16 GiB maximum, 20% buffer, priority 50.
- [x] Dynamically expanding 200 GB VHDX created on E:.
- [x] Ubuntu Server 24.04.5 LTS installed and booted.
- [x] Guest hostname is orbis.
- [x] Guest sees AMD-V/SVM virtualization flags.
- [x] /dev/kvm character device node exists (device presence only; acceleration not yet tested).
- [x] Temporary Default Switch interface has DHCP connectivity.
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

- [ ] Dynamic Memory ballooning behavior under changing host/guest memory demand.
- [ ] Guest has no forwarding between provisioning and management interfaces.
- [ ] /dev/kvm is usable and QEMU/KVM acceleration actually works.
- [ ] Guest resource baseline recorded under idle and controlled load.
- [ ] Docker Engine installed.
- [ ] Containerlab installed and version pinned.
- [ ] Containerlab can deploy a minimal topology.
- [ ] Provisioning-WAN disconnected after bootstrap.
- [ ] IPv4 and IPv6 isolation acceptance tests passed.

## Immediate next actions

### 1. Capture the guest resource baseline

Run in Ubuntu:

~~~bash
printf '\n=== CPU ===\n'
nproc
lscpu | grep -E 'Model name|CPU\(s\)|Thread|Core|Socket|Virtualization'

printf '\n=== MEMORY ===\n'
free -h
swapon --show
grep -E 'MemTotal|MemAvailable|SwapTotal|SwapFree' /proc/meminfo

printf '\n=== STORAGE ===\n'
df -h /
lsblk

printf '\n=== KVM DEVICE ===\n'
ls -l /dev/kvm
stat /dev/kvm
~~~

Record these values as the initial idle baseline. Do not infer ballooning success from the configured Hyper-V values alone.

### 2. Verify nested KVM acceleration

- Inspect /dev/kvm ownership and permissions.
- Install a minimal QEMU test package if required.
- Run a small QEMU test explicitly using KVM acceleration.
- Record the exact command and result.
- If KVM is unavailable, continue with FRR/Linux-container milestones; do not let CHR block the project.

### 3. Verify memory balloon behavior

After the idle baseline, compare Hyper-V Get-VMMemory and guest memory observations under controlled guest memory demand. Avoid exhausting guest RAM or creating host-wide memory pressure. Record what can actually be observed; if ballooning cannot be reliably measured, mark it unverified rather than assuming success.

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

- Confirm live Dynamic Memory balloon behavior.
- Confirm actual nested KVM acceleration.
- Confirm Docker/Containerlab versions before pinning them in project lock files.
- Design and test Containerlab's management network so it cannot create unintended egress.

## Session handover

**Next chat should start here:** Hyper-V Dynamic Memory is configured and verified (2/4/16 GiB, 20% buffer, priority 50), and M0.3 management networking/SSH has passed. Capture the Ubuntu idle resource baseline, then test actual nested KVM acceleration. Keep Provisioning-WAN attached until package/image provisioning is complete; do not begin the ISP topology until isolation has been tested.

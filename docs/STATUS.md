# ORBIS project status

Last updated: 2026-12-12

## Current milestone

**M0 — Foundation and isolation**

Current sub-step: **M0.3 — Guest installed; temporary SSH access works; establish permanent management access.**

Ubuntu Server is installed and running inside the Hyper-V VM. SSH access has been established through the temporary Hyper-V Default Switch adapter. The internal management adapter is present in the guest as a second interface but is currently DOWN and has not yet been mapped by MAC address.

## Host and VM configuration

| Item | Current target / reported state |
|---|---|
| Physical host | Main Windows 11 PC |
| Hypervisor | Hyper-V |
| VM name | Orbis |
| Generation | 2 |
| vCPU | 12 visible to guest |
| Memory | Guest currently reports 3.8 GiB RAM and 2.0 GiB swap |
| Dynamic Memory | Intended: 2 GB minimum, 4 GB startup, 16 GB maximum; host-side settings still need verification |
| Memory buffer | 20% intended |
| Memory priority | 50 intended |
| Virtual disk | 200 GB dynamically expanding VHDX |
| Disk path | E:\\Hyper-V\\Orbis\\Orbis.vhdx |
| Guest OS | Ubuntu Server 24.04.5 LTS |
| Kernel | Linux 6.8.0-155-generic |
| Architecture | x86-64 |
| Hyper-V CPU model | AMD Ryzen 9 7900X exposed to guest; 12 vCPUs |
| Nested virtualization | AMD-V/SVM virtualization flags exposed; /dev/kvm device node exists; actual KVM acceleration still unverified |
| Secure Boot | Microsoft UEFI Certificate Authority template |
| Automatic checkpoints | Disabled |
| Automatic start | Disabled |

The guest currently sees 3.8 GiB RAM. This is consistent with the intended 4 GB startup allocation, but does not prove that Hyper-V Dynamic Memory is enabled or that ballooning works. Verify with Get-VMMemory on Windows and observe guest memory while changing demand.

## Network adapters

Guest output:

| Guest interface | Current state | Address | Interpretation |
|---|---|---|---|
| eth0 | UP | 172.30.216.233/20 | DHCP address on Hyper-V Default Switch; SSH currently works through this path |
| eth1 | DOWN | None | Expected to be the Orbis-MGMT adapter, but confirm by matching MAC addresses |
| lo | UP | 127.0.0.1/8, ::1/128 | Loopback |

Current guest default route:

- IPv4 default via 172.30.208.1 on eth0.
- This is the temporary provisioning route and must be removed when Provisioning-WAN is disconnected.

Planned permanent management addressing:

| Endpoint | Address |
|---|---|
| Windows host vEthernet (Orbis-MGMT) | 172.31.250.1/24 |
| Ubuntu guest management interface | 172.31.250.2/24 |
| Default gateway on management interface | None |
| DNS on management interface | None required for the initial static management link |

Do not assume eth0/eth1 ordering. Match guest interface MAC addresses against Get-VMNetworkAdapter -VMName Orbis before applying Netplan.

## SSH

- OpenSSH access from Windows through the Default Switch is working, as reported by the operator.
- User requests MaxAuthTries 20 for the current setup.
- This setting has **not yet been confirmed applied**. Configure it using an sshd drop-in, validate with sshd -t, reload SSH, and verify with sshd -T | grep '^maxauthtries'.
- Do not weaken unrelated SSH settings or enable root login as part of this change.

## Confirmed vs unconfirmed

### Done / reported

- [x] ORBIS GitHub repository created: Nemeth-Tamas/ORBIS.
- [x] Hyper-V VM created on the main Windows PC.
- [x] VM configured with 12 virtual processors; guest sees 12.
- [x] Dynamically expanding 200 GB VHDX created on E:.
- [x] Ubuntu Server 24.04.5 LTS installed and booted.
- [x] Guest hostname is orbis.
- [x] Guest sees AMD-V/SVM CPU virtualization flags.
- [x] /dev/kvm character device node exists.
- [x] Temporary Default Switch interface has DHCP connectivity.
- [x] SSH access through the Default Switch works.
- [x] Internal Orbis-MGMT switch and second VM adapter were created; guest eth1 is currently DOWN.

### Not yet verified

- [ ] Hyper-V Dynamic Memory settings confirmed with Get-VMMemory.
- [ ] Dynamic Memory ballooning behavior confirmed in Ubuntu.
- [ ] SSH MaxAuthTries 20 configured and verified.
- [ ] Guest interface MAC addresses matched to Hyper-V adapter names/switches.
- [ ] Static guest management address 172.31.250.2/24 configured.
- [ ] Windows can SSH to guest over Orbis-MGMT.
- [ ] Management interface has no default route.
- [ ] Guest has no forwarding between provisioning and management interfaces.
- [ ] /dev/kvm is usable and QEMU/KVM acceleration actually works.
- [ ] Docker Engine installed.
- [ ] Containerlab installed.
- [ ] Containerlab can deploy a minimal topology.
- [ ] Provisioning-WAN disconnected after bootstrap.
- [ ] IPv4 and IPv6 isolation acceptance tests passed.

## Immediate next actions

### 1. Configure SSH authentication retry limit

On Ubuntu, create /etc/ssh/sshd_config.d/00-orbis.conf with:

~~~bash
sudo tee /etc/ssh/sshd_config.d/00-orbis.conf >/dev/null <<'EOF'
MaxAuthTries 20
EOF

sudo sshd -t &&
sudo systemctl reload ssh &&
sudo sshd -T | grep '^maxauthtries'
~~~

Expected verification output: maxauthtries 20.

### 2. Verify Hyper-V settings and adapter mapping from elevated Windows PowerShell

~~~powershell
Get-VM -Name Orbis | Format-List Name, State, Generation, ProcessorCount
Get-VMMemory -VMName Orbis | Format-List DynamicMemoryEnabled, Startup, Minimum, Maximum, Buffer, Priority
Get-VMNetworkAdapter -VMName Orbis | Format-Table Name, SwitchName, MacAddress, Status
~~~

### 3. Match guest interface MAC addresses

Run in Ubuntu:

~~~bash
for i in /sys/class/net/eth*; do
  printf '%s  ' "$(basename "$i")"
  cat "$i/address"
done

ip -br link
ip -br address
~~~

Compare these MAC addresses with the Hyper-V adapter output. Identify which guest interface is attached to Orbis-MGMT before changing network configuration.

### 4. Configure and verify management networking

- Assign 172.31.250.2/24 to the guest interface attached to Orbis-MGMT.
- Do not configure a gateway or public DNS on the management interface.
- Keep the Default Switch path available temporarily while testing the new management path.
- Verify Windows can reach and SSH to 172.31.250.2.
- Verify that management does not become a forwarding path.

### 5. Verify KVM and memory behavior

- Check /dev/kvm permissions and test opening/using KVM from the guest.
- Run a small QEMU/KVM acceleration check before deciding whether CHR is practical.
- Verify Hyper-V memory configuration and guest balloon response.
- If KVM is unavailable, continue with FRR/Linux-container milestones; do not let CHR block the project.

### 6. Install the lab runtime

- Install Docker Engine.
- Install and pin Containerlab.
- Record exact versions and image references.
- Deploy a minimal topology before adding ISP infrastructure.

### 7. Prove isolation

Before normal experiments:
- Disconnect Provisioning-WAN.
- Confirm the management interface has no default route.
- Confirm no forwarding between management and provisioning interfaces.
- Verify simulated nodes cannot reach public IPv4 or IPv6 destinations.
- Verify DNS does not silently fall back to public resolvers.
- Confirm Windows-to-Orbis management SSH still works.

## Decisions still open

- Confirm actual Hyper-V Dynamic Memory settings and balloon behavior.
- Confirm which guest interface maps to Orbis-MGMT by MAC address.
- Confirm MaxAuthTries 20 after applying the sshd drop-in.
- Confirm actual nested KVM acceleration.
- Confirm Docker/Containerlab versions before pinning them in project lock files.
- Decide whether Containerlab's management network needs a custom, non-egress configuration after inspecting its default behavior.

## Session handover

**Next chat should start here:** set and verify SSH MaxAuthTries 20, verify Hyper-V Dynamic Memory from Windows, and match guest NICs to Hyper-V adapters by MAC. Then configure 172.31.250.2/24 on the actual Orbis-MGMT interface and prove SSH works there before disconnecting the Default Switch adapter. Do not start building the ISP topology until the management path and isolation boundary are understood.

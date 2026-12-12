# ORBIS project status

Last updated: 2026-12-12

## Current milestone

**M0 — Foundation and isolation: In progress**

Current focus: **M0.6 — Install Docker Engine and Containerlab.**

The Hyper-V VM, Ubuntu guest and permanent management SSH path are working. Hyper-V Dynamic Memory is configured and verified. The initial guest resource baseline has been captured. We are deliberately deferring deeper balloon-pressure testing and nested-KVM/CHR validation so they do not delay the FRRouting-based miniature Internet.

## Host and VM

| Item | Confirmed state |
|---|---|
| Host | Main Windows 11 PC |
| Hypervisor | Hyper-V |
| VM | Orbis, Generation 2, running |
| CPU | 12 vCPU; AMD Ryzen 9 7900X exposed |
| Dynamic Memory | Enabled; 2 GiB minimum, 4 GiB startup, 16 GiB maximum |
| Memory buffer / priority | 20% / 50 |
| Disk | 200 GB dynamically expanding VHDX on E: |
| Guest | Ubuntu Server 24.04.5 LTS |
| Kernel | Linux 6.8.0-155-generic |

## Initial guest resource baseline

Captured while idle:

| Resource | Observation |
|---|---|
| vCPU | 12 |
| Guest-visible RAM | 1.8 GiB |
| Used / free / available RAM | 506 MiB / 1.2 GiB / 1.3 GiB |
| Swap | 2 GiB configured, 0 used |
| Root filesystem | 195 GiB total; 4.8 GiB used; 181 GiB available |
| Virtual disk | 200 GB |
| Hyper-V balloon driver | hv_balloon loaded |
| Hyper-V VMBus | hv_vmbus loaded |
| KVM modules | kvm_amd and kvm loaded |
| KVM device | /dev/kvm exists, root:kvm, mode 0660 |

The guest initially reported about 3.8 GiB RAM and later reported 1.8 GiB. The latter is consistent with Hyper-V allocating near the configured 2 GiB minimum. The balloon driver is loaded, but no controlled host-pressure experiment has been run. This is intentionally deferred and is not a blocker for FRR containers.

AMD-V is exposed and KVM modules/device exist, but QEMU acceleration has not been tested. MikroTik CHR and other VM-based appliances are optional future work. The initial Internet will use FRRouting containers and does not require nested KVM.

## Network and SSH

| Guest interface | Hyper-V adapter | Switch | Address |
|---|---|---|---|
| eth0 | Provisioning-WAN | Default Switch | DHCP; last observed 172.30.222.89/20 |
| eth1 | Management | Orbis-MGMT (Internal) | 172.31.250.2/24 |

- Windows host Orbis-MGMT: 172.31.250.1/24.
- Ubuntu eth1 has no default gateway.
- Ubuntu-to-Windows ping: 3/3 replies.
- Windows TCP/22 and SSH login to 172.31.250.2 succeeded over Orbis-MGMT.
- SSH MaxAuthTries is configured as 20 and verified with sshd -T.
- Provisioning-WAN remains attached for package and image downloads.

## Confirmed

- [x] Hyper-V Generation 2 VM on the main Windows PC.
- [x] 12 vCPU.
- [x] Dynamic Memory verified: 2/4/16 GiB, 20% buffer, priority 50.
- [x] Dynamically expanding 200 GB VHDX on E:.
- [x] Ubuntu Server 24.04.5 installed.
- [x] Management network configured and Windows SSH tested successfully.
- [x] SSH MaxAuthTries 20 configured and verified.
- [x] Initial CPU, RAM, swap and storage baseline recorded.
- [x] hv_balloon, hv_vmbus, kvm_amd and kvm modules loaded; /dev/kvm exists.

## Outstanding / deferred

- [ ] Docker Engine installed.
- [ ] Containerlab installed and pinned.
- [ ] Minimal Containerlab topology deployed and tested.
- [ ] Lab management network designed to prevent unintended egress.
- [ ] No forwarding between provisioning and management interfaces.
- [ ] IPv4 and IPv6 egress isolation tests passed.
- [ ] Provisioning-WAN disconnected after package/image provisioning.
- [ ] Controlled balloon-pressure test — deferred, not required for FRR containers.
- [ ] QEMU/KVM acceleration test — deferred until a VM-based appliance is needed.

## Immediate next actions

1. Install Docker Engine from its official Ubuntu APT repository.
2. Install pinned Containerlab v0.83.0.
3. Verify Docker and Containerlab versions and run hello-world.
4. Create the first two-router FRR topology in Git.
5. Explicitly design and test the Containerlab management network before ordinary experiments; simulated nodes must not have accidental physical/public egress.

Official installation references:
- Docker: https://docs.docker.com/engine/install/ubuntu/
- Containerlab: https://containerlab.dev/install/

## Scope decision

Do not spend more time on infrastructure checks that do not block FRR. Nested KVM and MikroTik CHR are deferred to the later interoperability milestone. Deep Dynamic Memory balloon testing is optional; the configured limits and loaded balloon driver are recorded.

## Session handover

**Next action:** install Docker Engine and pinned Containerlab v0.83.0, then build the first two-FRR-router topology. Keep the scope on getting the miniature Internet running. Maintain the isolation boundary and prove no simulated egress before experiments.

# ORBIS project status

Last updated: 2026-12-12

## Current milestone

**M0 — Foundation and isolation: In progress**

Current focus: **M0.7 — Deploy the first two-AS Internet topology.**

The Hyper-V VM, Ubuntu guest, management SSH path, Docker Engine and Containerlab are installed. Docker's hello-world test passed. The first dual-stack eBGP topology and its tests are now committed, but have **not yet been deployed**. We are keeping the next steps focused on getting real routers exchanging routes.

## Host and VM

| Item | Confirmed state |
|---|---|
| Physical host | Main Windows 11 PC; not Nimbus |
| Hypervisor | Hyper-V |
| VM | Orbis, Generation 2, running |
| CPU | 12 vCPU; AMD Ryzen 9 7900X exposed |
| Dynamic Memory | Enabled; 2 GiB minimum, 4 GiB startup, 16 GiB maximum |
| Memory buffer / priority | 20% / 50 |
| Virtual disk | 200 GB dynamically expanding VHDX on E: |
| Guest OS | Ubuntu Server 24.04.5 LTS |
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
| Hyper-V balloon driver | hv_balloon loaded |
| Hyper-V VMBus | hv_vmbus loaded |
| KVM modules | kvm_amd and kvm loaded |
| KVM device | /dev/kvm exists, root:kvm, mode 0660 |

The guest initially reported about 3.8 GiB RAM and later reported 1.8 GiB, consistent with Hyper-V allocating near the configured 2 GiB minimum. The balloon driver is loaded; a controlled host-pressure experiment is deferred.

AMD-V is exposed and KVM modules/device exist, but QEMU acceleration has not been tested. Nested KVM is not required for FRRouting containers. MikroTik CHR remains optional future work.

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
- Provisioning-WAN remains attached temporarily for package and image downloads.

## Installed software

| Component | Installed version | Verification |
|---|---:|---|
| Docker Engine (client/server) | 29.10.2 | Installed; hello-world container ran successfully |
| containerd | 2.4.3 | Reported by docker version |
| runc | 1.5.3 | Reported by docker version |
| Docker Compose plugin | 5.8.1 | Version command passed |
| Containerlab | 0.83.0, commit fb20edd45 | Version command passed |

Docker reports 12 CPUs, 1.855 GiB total guest memory, cgroup v2 and the overlayfs containerd snapshotter. The hello-world test was run with sudo. Non-root access through both the docker and clab_admins groups has not yet been verified.

The package message “No VM guests are running outdated hypervisor (qemu) binaries on this host” is a package-maintenance status message, not a nested-KVM acceleration test.

## First topology committed — not yet deployed

Topology: **NovaTel (AS65101) — dual-stack eBGP — FiberLink (AS65102)**, with one synthetic customer LAN behind each ISP.

- IPv4 and IPv6 eBGP sessions over a point-to-point link.
- Each ISP advertises only its own customer prefix.
- Explicit inbound and outbound prefix-list/route-map policy.
- Customer endpoints use their local ISP as the default gateway.
- ISP routers have no default route, so the lab does not have public Internet transit.
- Data-plane links are Containerlab veth pairs inside Orbis; no physical Hyper-V switch is involved.
- Containerlab management bridge is configured for no IP masquerading and external access disabled. This is a proposed isolation control until the deployed lab passes the egress tests.

Images selected and version-pinned by tag:
- quay.io/frrouting/frr:containerlab-10.7.1
- wbitt/network-multitool:3.24.4

Images have not yet been pulled; registry digests are not recorded yet.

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
- [x] Docker Engine 29.10.2 installed.
- [x] Docker hello-world test passed.
- [x] Docker Compose 5.8.1 installed.
- [x] Containerlab 0.83.0 installed and version verified.
- [x] First dual-stack eBGP topology, router configs and test/deploy scripts committed to GitHub.

## Outstanding

- [ ] Add notmikee to docker and clab_admins groups; reconnect and verify non-root access.
- [ ] Pull pinned FRR and network-multitool images; record immutable digests.
- [ ] Deploy the first topology.
- [ ] Verify IPv4 and IPv6 eBGP sessions are Established.
- [ ] Verify both customer prefixes are learned and installed.
- [ ] Verify bidirectional IPv4 and IPv6 customer connectivity.
- [ ] Verify simulated customers cannot reach public IPv4 or IPv6 destinations.
- [ ] Audit host forwarding and Docker firewall rules; no forwarding between Provisioning-WAN, Orbis-MGMT and the lab.
- [ ] Disconnect Provisioning-WAN after all required images/packages are available and repeat isolation tests.

## Deferred by design

- Controlled Dynamic Memory balloon-pressure test — not required for FRR containers.
- QEMU/KVM acceleration test — only needed if a future experiment requires VM-based appliances such as MikroTik CHR.
- MikroTik CHR interoperability — later milestone, not a blocker for the first Internet.

## Next actions

1. Run: sudo usermod -aG docker,clab_admins notmikee
2. Exit the SSH session and reconnect; verify groups, docker ps and containerlab version without sudo.
3. Pull the two pinned images using scripts/pull-first-network-images.sh.
4. Record the image digests from the script output.
5. Deploy with bash scripts/deploy-first-network.sh.
6. Run bash scripts/test-first-network.sh and send the complete output.
7. Do not declare isolation complete until the explicit egress and forwarding checks pass.

## Session handover

**Next action:** finish non-root group membership, pull the two pinned images, then deploy the committed NovaTel/FiberLink eBGP topology. Keep the scope on bringing up BGP and proving dual-stack customer reachability. Nested KVM is optional and deferred.

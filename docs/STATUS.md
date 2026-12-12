# ORBIS project status

Last updated: 2026-12-12

## Current milestone

**M0 — Foundation: Passed. M1 — First two-AS Internet: In progress.**

Current focus: **M1.1 — Validate the deployed NovaTel/FiberLink dual-stack eBGP topology.**

The Hyper-V VM now uses fixed 16 GiB memory. The Ubuntu guest, management SSH path, Docker Engine and Containerlab are operational. The first four-node Containerlab topology has been deployed successfully. Both customer containers are healthy and both FRR router containers are running. BGP sessions, route exchange, customer-to-customer forwarding and isolation have not yet been verified.

## Host and VM

| Item | Confirmed state |
|---|---|
| Physical host | Main Windows 11 PC; not Nimbus |
| Hypervisor | Hyper-V |
| VM | Orbis, Generation 2, running |
| CPU | 12 vCPU; AMD Ryzen 9 7900X exposed |
| Memory | Fixed 16 GiB; Dynamic Memory disabled |
| Virtual disk | 200 GB dynamically expanding VHDX on E: |
| Guest OS | Ubuntu Server 24.04.5 LTS |
| Kernel | Linux 6.8.0-155-generic |

## Current guest resource baseline

Captured after switching Hyper-V to fixed 16 GiB and rebooting:

| Resource | Observation |
|---|---|
| vCPU | 12 |
| Guest-visible RAM | 15 GiB (free -h display) |
| Used / free / available RAM | 1.1 GiB / 13 GiB / 14 GiB |
| Swap | 2 GiB configured, 0 used |
| Docker-reported memory | 16,766,554,112 bytes (approximately 15.62 GiB) |
| Docker-reported CPUs | 12 |
| Root filesystem | 195 GiB total; previously observed 4.8 GiB used and 181 GiB available |
| Hyper-V balloon driver | hv_balloon loaded |
| Hyper-V VMBus | hv_vmbus loaded |
| KVM modules | kvm_amd and kvm loaded |
| KVM device | /dev/kvm exists, root:kvm, mode 0660 |

Hyper-V Dynamic Memory was initially enabled during provisioning but has now been disabled. The VM is configured with fixed 16 GiB. The balloon driver may remain loaded in the guest kernel; its presence does not mean Hyper-V Dynamic Memory is still enabled.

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

## Installed software and access

| Component | Installed version | Verification |
|---|---:|---|
| Docker Engine (client/server) | 29.10.2 | Installed; hello-world container ran successfully |
| containerd | 2.4.3 | 2.4.3 reported by Docker |
| runc | 1.5.3 | 1.5.3 reported by Docker |
| Docker Compose plugin | 5.8.1 | Version command passed |
| Containerlab | 0.83.0, commit fb20edd45 | Version command passed |

- User notmikee is a member of both docker and clab_admins.
- Non-root docker info, docker ps and containerlab version succeeded.
- Docker reports 12 CPUs and approximately 15.62 GiB memory.
- Docker uses cgroup v2 and the overlayfs containerd snapshotter.

The package message “No VM guests are running outdated hypervisor (qemu) binaries on this host” is a package-maintenance status message, not a nested-KVM acceleration test.

## First topology — successfully deployed; routing validation pending

Topology: **NovaTel (AS65101) — dual-stack eBGP — FiberLink (AS65102)**, with one synthetic customer LAN behind each ISP.

### Deployment result

Successful deployment was run with:

~~~bash
bash scripts/deploy-first-network.sh
~~~

Containerlab 0.83.0 created the management network and all four containers, then created all three data-plane links:

- customer-novatel:eth1 ↔ novatel:eth1
- novatel:eth2 ↔ fiberlink:eth2
- fiberlink:eth1 ↔ customer-fiberlink:eth1

The subsequent containerlab inspect --topo topology/first-network.clab.yml reported:

| Container | Role | Management IPv4 | Observed state |
|---|---|---:|---|
| clab-orbis-firstnet-customer-fiberlink | FiberLink customer | 172.31.251.2 | Running, healthy |
| clab-orbis-firstnet-customer-novatel | NovaTel customer | 172.31.251.3 | Running, healthy |
| clab-orbis-firstnet-fiberlink | FiberLink AS65102 | 172.31.251.4 | Running |
| clab-orbis-firstnet-novatel | NovaTel AS65101 | 172.31.251.5 | Running |

The first deployment attempt stopped before creating containers because the FRR startup-config paths incorrectly pointed inside topology/configs. The topology now correctly uses ../configs/first-network/... paths, resolved relative to the topology file's directory. The subsequent deployment succeeded.

### Configured routing design

- IPv4 and IPv6 eBGP sessions over a point-to-point link.
- Each ISP advertises only its own customer prefix.
- Explicit inbound and outbound prefix-list/route-map policy.
- Customer endpoints use their local ISP as the default gateway.
- ISP routers have no default route, so the lab does not have public Internet transit.
- Data-plane links are Containerlab veth pairs inside Orbis; no physical Hyper-V switch is involved.
- Containerlab management bridge is configured with IP masquerading disabled and external access disabled.

**Important:** Container startup is confirmed; BGP Established state, route installation, bidirectional customer connectivity, public egress failure and host-level isolation are not yet confirmed.

### Images

Pulled locally by the user:

- quay.io/frrouting/frr:containerlab-10.7.1
- wbitt/network-multitool:3.24.4

Immutable RepoDigests have not yet been captured in the project documentation.

## Confirmed

- [x] Hyper-V Generation 2 VM on the main Windows PC.
- [x] 12 vCPU.
- [x] Fixed 16 GiB memory; Dynamic Memory disabled and setting verified after reboot.
- [x] Dynamically expanding 200 GB VHDX on E:.
- [x] Ubuntu Server 24.04.5 installed.
- [x] Management network configured and Windows SSH tested successfully.
- [x] SSH MaxAuthTries 20 configured and verified.
- [x] Initial CPU, RAM, swap and storage baseline recorded; fixed-memory baseline captured.
- [x] hv_balloon, hv_vmbus, kvm_amd and kvm modules loaded; /dev/kvm exists.
- [x] Docker Engine 29.10.2 installed.
- [x] Docker hello-world test passed.
- [x] Docker Compose 5.8.1 installed.
- [x] Containerlab 0.83.0 installed and version verified.
- [x] notmikee non-root Docker and Containerlab access verified.
- [x] FRR and customer endpoint images pulled.
- [x] First topology deployed: four containers running, both customer endpoints healthy, three data-plane links created.

## Outstanding

- [ ] Capture immutable RepoDigests for both pulled images.
- [ ] Inspect IPv4 and IPv6 BGP summaries on both routers; verify both sessions are Established.
- [ ] Verify each ISP has learned and installed the other ISP's exact IPv4 and IPv6 customer prefixes.
- [ ] Verify bidirectional IPv4 customer connectivity.
- [ ] Verify bidirectional IPv6 customer connectivity.
- [ ] Verify IPv4 and IPv6 traceroutes cross the two ISP routers.
- [ ] Verify neither ISP router has an IPv4 or IPv6 default route.
- [ ] Verify neither customer can reach public IPv4 or IPv6 test destinations.
- [ ] Audit Ubuntu host forwarding and Docker firewall rules; prove no forwarding between Provisioning-WAN, Orbis-MGMT and the lab.
- [ ] Disconnect Provisioning-WAN after required images/packages are available and repeat isolation tests.

## Deferred by design

- Controlled Dynamic Memory balloon-pressure test — Dynamic Memory is disabled; not required for FRR containers.
- QEMU/KVM acceleration test — only needed if a future experiment requires VM-based appliances such as MikroTik CHR.
- MikroTik CHR interoperability — later milestone, not a blocker for the first Internet.

## Next actions

1. Inspect both IPv4 and IPv6 BGP summaries on NovaTel and FiberLink.
2. Inspect the IPv4 and IPv6 routing tables for the remote customer prefixes.
3. Test bidirectional customer ping and traceroute over both address families.
4. Run the committed acceptance script after confirming its output matches the live topology.
5. Capture both image RepoDigests.
6. Complete host-level forwarding/firewall and disconnected-WAN isolation tests before declaring M0/M1 isolation acceptance passed.

## Session handover

**Current state:** ORBIS runs on the main Windows PC in a Hyper-V VM with fixed 16 GiB RAM and 12 vCPU. Docker 29.10.2 and Containerlab 0.83.0 work without sudo. The first NovaTel/FiberLink topology is deployed; four containers are running and both customer containers are healthy.

**Next action:** inspect IPv4 and IPv6 BGP summaries on both FRR routers. Do not claim BGP or customer connectivity is working until those checks pass. Isolation is also still unverified. Default development workflow is VS Code Remote SSH: provide exact file paths and code in chat for the user to apply, unless the user explicitly requests direct GitHub edits.

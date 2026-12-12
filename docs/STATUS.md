# ORBIS project status

Last updated: 2026-12-12

## Current milestone

**M0 — Foundation and practical isolation: Passed. M1 — First two-AS Internet: Passed.**

Current focus: **M2 — Interior routing and redundancy.**

The Hyper-V VM uses fixed 16 GiB memory. Ubuntu, management SSH, Docker Engine and Containerlab are operational. The four-node NovaTel/FiberLink topology is running. All four dual-stack eBGP sessions are Established, both remote customer prefixes are installed on each ISP, bidirectional customer pings pass over IPv4 and IPv6, and traceroutes show the expected two-AS path. The persistent host-forwarding policy blocks the tested host-gateway bypass and has been reapplied successfully after a Docker daemon restart.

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

## Host forwarding firewall and isolation

Observed host state on 2026-12-12:

| Setting | Observation |
|---|---|
| IPv4 forwarding | enabled (net.ipv4.ip_forward=1) |
| IPv6 forwarding | disabled (net.ipv6.conf.all.forwarding=0) |
| IPv4 FORWARD policy | DROP |
| IPv4 DOCKER-USER before manual hardening | empty |
| IPv6 DOCKER-USER before manual hardening | empty |
| Docker management network | Internal=false |
| Docker bridge masquerading | disabled for ORBIS management bridge |
| Docker IPv4 gateway mode | nat-unprotected |
| Host INPUT / OUTPUT policies | ACCEPT / ACCEPT |

Docker's DOCKER-FORWARD chain accepted packets originating on the ORBIS management bridge despite the general IPv4 FORWARD DROP policy. The user manually inserted IPv4 and IPv6 DOCKER-USER rules to drop forwarded traffic both from and into the management bridge.

A forced IPv4 route was installed temporarily inside the NovaTel customer container for 1.1.1.1/32 via 172.31.251.1. Three ping packets failed to escape; the IPv4 DOCKER-USER DROP counter increased by 3 packets / 252 bytes. The temporary route was removed. The complete dual-stack customer acceptance suite still passed afterward.

**Persistent policy installed and acceptance passed (2026-12-12):** the repository changes have been pulled to Orbis; scripts/install-host-isolation.sh installed and enabled orbis-host-isolation.service. The supplied systemd log shows the service starting after Docker and successfully installing IPv4 and IPv6 ORBIS forwarding rules for br-c6016bb43263. The expanded scripts/test-first-network.sh passed the full dual-stack routing/customer suite, verified both address-family rule sets and service enablement, then forced each customer to route 1.1.1.1/32 through 172.31.251.1. Both probes failed as intended and the IPv4 ORBIS DROP counter increased from 0 to 2 packets. The temporary routes were removed by the test. The deploy script also reapplies the policy after Containerlab creates the bridge.

**Docker restart persistence verified (2026-12-12):** after `sudo systemctl restart docker`, the systemd journal showed orbis-host-isolation.service stopping and starting again. The service rediscovered orbis-firstnet-mgmt as br-c6016bb43263 and logged successful IPv4/IPv6 rule installation. Both `iptables -C DOCKER-USER -j ORBIS-ISOLATION` and `ip6tables -C DOCKER-USER -j ORBIS-ISOLATION` returned success. This confirms the policy is reapplied after a Docker restart.

**Scope note:** this is a personal learning lab, not a production security boundary. Host-local INPUT, exhaustive Windows/Hyper-V hardening, a separate guest-reboot test, forced IPv6 forwarding (disabled in the guest), and a disconnected-WAN test are not required for the current project scope. Revisit them if real home/CELLNET networks are ever attached or the threat model changes.

**Scope limitation:** DOCKER-USER filters routed FORWARD traffic. It does not filter same-bridge Layer-2 traffic or host-local INPUT/OUTPUT. Host INPUT/OUTPUT currently use ACCEPT policies. Windows/Hyper-V routing and the disconnected-Provisioning-WAN case have not been tested.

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

## First topology — functional and core isolation acceptance passed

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

**Functional acceptance: Passed.** All four IPv4/IPv6 eBGP sessions were Established on the four summaries. Each ISP installed the other ISP's exact IPv4 and IPv6 customer prefix. Both customers passed three-packet bidirectional pings over both address families with 0% packet loss. Traceroutes showed the expected customer gateway → inter-AS peer → remote customer path. Both ISPs had no default route, and public IPv4/IPv6 egress tests through the ISP routers failed.

**Host-forwarding acceptance: passed for the current lab scope.** The installed IPv4 and IPv6 DOCKER-USER rule sets were verified, and the systemd service is enabled. Forced IPv4 host-gateway probes from both customer containers failed; the IPv4 DROP counter increased from 0 to 2 packets. The entire dual-stack routing/customer acceptance suite passed in the same run. Docker restart persistence was subsequently verified: the service ran again, reinstalled both rule sets, and both DOCKER-USER jump checks returned success. Additional production-style boundary audits are intentionally out of scope for this personal lab.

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
- [x] All four dual-stack eBGP sessions Established.
- [x] Both ISPs installed the remote IPv4 and IPv6 customer prefixes.
- [x] Bidirectional IPv4 customer connectivity; all recorded pings 3/3, 0% loss.
- [x] Bidirectional IPv6 customer connectivity; all recorded pings 3/3, 0% loss.
- [x] IPv4 and IPv6 traceroutes show the two-AS path.
- [x] Neither ISP router has an IPv4 or IPv6 default route.
- [x] Both customers fail public IPv4 and IPv6 egress tests through their ISP.
- [x] IPv4/IPv6 ORBIS-ISOLATION policy installed through the persistent systemd service.
- [x] orbis-host-isolation.service enabled; startup log confirms the policy applied after Docker started.
- [x] Expanded acceptance suite verified IPv4 and IPv6 DOCKER-USER jumps and both forwarding DROP directions.
- [x] Forced IPv4 host-gateway bypass failed from both customers; DROP counter increased from 0 to 2 packets.
- [x] Temporary forced routes removed; all dual-stack customer reachability tests still passed.
- [x] Docker daemon restart triggered orbis-host-isolation.service; service reinstalled IPv4/IPv6 policy successfully.
- [x] IPv4 and IPv6 DOCKER-USER jump checks both returned success after Docker restart.

## Outstanding

No blocking M0/M1 acceptance tasks remain.

Optional housekeeping: record immutable image RepoDigests if useful for a future reproducibility exercise.

## Deferred by design

- Controlled Dynamic Memory balloon-pressure test — Dynamic Memory is disabled; not required for FRR containers.
- QEMU/KVM acceleration test — only needed if a future experiment requires VM-based appliances such as MikroTik CHR.
- MikroTik CHR interoperability — later milestone, not a blocker for the first Internet.

## Next actions

1. Begin M2 by adding internal routers to NovaTel and FiberLink.
2. Configure OSPFv2/OSPFv3 inside each AS and validate internal route propagation.
3. Keep the topology YAML user-authored; supporting configs, scripts and documentation can be maintained separately.

## Session handover

**Current state:** ORBIS runs on the main Windows PC in a Hyper-V VM with fixed 16 GiB RAM and 12 vCPU. Docker 29.10.2 and Containerlab 0.83.0 work without sudo. NovaTel AS65101 and FiberLink AS65102 pass dual-stack BGP, route exchange, customer reachability and path-trace checks. The persistent IPv4/IPv6 host-forwarding policy is installed and enabled; forced IPv4 host-egress probes from both customers were blocked. Docker restart persistence was also verified: the systemd service reapplied the rules and both IPv4/IPv6 DOCKER-USER jumps were present afterward.

**Next action:** start M2 (internal routing and OSPF). The user prefers to author topology YAML personally; supporting scripts and documentation may be maintained directly on GitHub when requested. ORBIS is a personal learning lab; do not expand the security checklist into production-style hardening without a concrete reason.

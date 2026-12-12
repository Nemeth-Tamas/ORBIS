# ORBIS

**A reproducible, isolated miniature Internet built as a multi-vendor learning lab.**

ORBIS runs on the main Windows PC (not Nimbus). The goal is to create a small, realistic Internet ecosystem with competing autonomous systems, ISPs, transit, an Internet exchange, dual-stack routing, DNS, residential and enterprise customers, traffic impairment, failures and recovery.

The primary interactive environment is now **GNS3**. The earlier Containerlab implementation remains in the repository as a working, tested reference and automation platform.

## Current direction

- **GNS3 GUI on Windows** for the visual topology, device consoles, links and packet captures.
- **Dynamips** for classic Cisco IOS routers.
- **QEMU** for virtual appliances such as Cisco CSR1000v and MikroTik CHR.
- **Docker** for lightweight FRRouting and Linux service nodes.
- **Containerlab** remains available for repeatable container-based experiments and the completed first two-AS proof of concept.
- **GitHub is the durable source of truth** for project decisions, sanitized configurations, experiments, status and handovers.

The GNS3 compute backend used by the current project (GNS3 VM, local server or remote server) still needs to be recorded. GNS3 recommends using its VM on Windows for QEMU-based appliances and more complex topologies; see the [GNS3 getting-started documentation](https://docs.gns3.com/docs).

## Current multi-vendor bench

All four devices have booted and their consoles are accessible. **They are not yet connected to one another and no ORBIS IP addressing or routing configuration has been applied to them.**

| Temporary test role | ASN (proposed) | Device | Execution engine | Observed software |
|---|---:|---|---|---|
| Titan Transit | 65001 | Cisco 7200 | Dynamips | IOS 12.4(24)T5 |
| FiberLink | 65102 | Cisco CSR1000v | QEMU | CSR1000v IOS-XE image selected: csr1000v-universalk9.17.03.06-serial.qcow2; boot log reported IOS-XE 17.3.05 |
| NovaTel | 65101 | MikroTik CHR | QEMU | RouterOS 7.24.5 |
| AtlasNet | 65002 | FRRouting | Docker | FRR 10.3 |

These provider labels and ASNs are the proposed first interoperability-test mapping, not yet configured or a final commercial topology.

### First proposed test

A simple four-AS chain will let us practise eBGP across different network operating systems:

~~~text
Titan Transit       FiberLink          NovaTel            AtlasNet
Cisco 7200  -------- CSR1000v ---------- MikroTik CHR ----- FRRouting
AS65001              AS65102             AS65101            AS65002
~~~

The immediate goal is not to build the entire Internet at once. First we will identify the GNS3 compute server, save the project, inspect the actual interfaces, connect the four routers, and then configure IPv4/IPv6 and eBGP one link at a time.

## Existing platform and Containerlab work

The project originally began on this stack, which remains operational and is not being discarded:

| Layer | Confirmed implementation |
|---|---|
| Physical host | Main Windows 11 PC |
| Hypervisor | Hyper-V |
| Linux VM | Orbis, Ubuntu Server 24.04.5 LTS |
| VM CPU | 12 vCPU |
| VM memory | Fixed 16 GiB; Dynamic Memory disabled |
| VM disk | 200 GB dynamically expanding VHDX on E:\Hyper-V\Orbis |
| Container runtime | Docker Engine 29.10.2 |
| Containerlab | 0.83.0 |

Containerlab deployed NovaTel AS65101 and FiberLink AS65102 with one synthetic customer behind each. The four IPv4/IPv6 eBGP sessions, customer reachability, route exchange and path traces passed. The practical host-forwarding isolation policy was installed and its Docker-restart persistence was verified. See [Experiment 001](docs/experiments/001-two-as-ebgp.md) and [current status](docs/STATUS.md).

The Orbis VM is a separate existing lab host. Do not assume it is the GNS3 compute server until that is explicitly checked.

## Project principles

1. **Isolation first, proportionately.** Simulated networks must not accidentally provide transit to the real Internet, physical home network or CELLNET.
2. **Reproducibility.** Keep topologies, sanitized configurations, experiments and results in Git.
3. **Learn by doing.** The user manually creates the topology and types device commands.
4. **Incremental validation.** Test the current step, then move on. Avoid exhaustive production-style hardening and unnecessary diagnostic rabbit holes.
5. **Multi-vendor realism.** Use Cisco, MikroTik and FRRouting where they provide useful interoperability learning; add other vendors when justified.
6. **Document reality.** Proposed, configured, running, tested and verified are different states.
7. **Protect proprietary material.** Never commit router disk images, licensed software binaries, credentials, private keys or customer data.

## Intended Internet ecosystem

- Competing transit providers and regional ISPs.
- eBGP between autonomous systems and OSPF/IS-IS inside provider networks.
- An Internet exchange with a Layer-2 peering fabric, route server and bilateral peering.
- IPv4, IPv6, NAT44 and CGNAT.
- Recursive and authoritative DNS with an internally operated test hierarchy.
- Residential, mobile, hosting and enterprise customer networks.
- Simulated bandwidth, latency, jitter, congestion and packet loss.
- Redundant links, route failures, convergence and automatic recovery.
- Virtual home and CELLNET networks in a later phase.

All addresses and traffic are synthetic and lab-only. See [the addressing plan](docs/addressing-plan.md).

## Repository map

- docs/STATUS.md — exact current state and next action.
- docs/architecture.md — platform, network planes and intended design.
- docs/roadmap.md — milestones and acceptance criteria.
- docs/addressing-plan.md — private-use ASNs and synthetic address allocations.
- docs/experiments/001-two-as-ebgp.md — completed Containerlab proof of concept.
- docs/handover/ — chat-to-chat project handovers.
- docs/security/host-isolation.md — practical isolation implementation and evidence.
- topology/, configs/, scripts/, systemd/ — original Containerlab implementation.

GNS3 project files and sanitized device configurations will be added after the project location and compute backend are confirmed. Cisco and other proprietary appliance images remain local and are never stored in Git.

## Working agreement

**The repository is the durable project memory.** At the start of a new chat, read README.md, docs/STATUS.md, docs/roadmap.md and the latest handover.

The user wants to learn by manually operating the lab:

- Explain the purpose of the current step.
- Give one small, exact GUI action or command at a time.
- The user types every command personally in the appropriate GNS3 console or VS Code Remote SSH terminal.
- Wait for the output before giving the next step.
- Do not silently execute commands, bulk-configure routers, generate a pile of scripts, or skip ahead.
- Show file paths and complete contents when a file needs to be created or edited.
- The user owns the GNS3 topology and router CLI configuration unless they explicitly ask for direct editing.
- When explicitly asked to update GitHub documentation or supporting files, make the requested repository changes and report the exact paths.

ORBIS is a personal learning lab, not a production ISP. Keep isolation sensible and avoid unnecessary security, uptime or diagnostic work that does not support the current milestone.

Never commit credentials, private keys, proprietary router images, production configurations containing secrets, customer data or sensitive packet captures.

## Current milestone

- **M0 — Host foundation and practical isolation:** Passed.
- **M1 — Containerlab dual-stack two-AS proof of concept:** Passed.
- **M2 — GNS3 multi-vendor bring-up:** In progress; all four initial devices boot and have working consoles.

See docs/STATUS.md for the precise handover.

# ORBIS

**A reproducible, isolated miniature Internet.**

ORBIS is a network-simulation project running on the main Windows PC. It will model multiple autonomous systems, competing ISPs, transit and peering, an Internet exchange, dual-stack routing, DNS, residential and enterprise customers, traffic impairment, failures and recovery.

The objective is to operate a small but realistic Internet ecosystem—not merely a collection of disconnected networking exercises.

## Project principles

1. **Isolation first.** Simulated networks must never accidentally provide transit to or from the real Internet or the physical home/CELLNET networks.
2. **Reproducibility.** Topologies, configuration, experiments and tests belong in Git.
3. **Incremental validation.** Each milestone has explicit acceptance tests; do not build the whole Internet before proving the first two routers work.
4. **Open source first.** FRRouting, Linux networking, Containerlab and standard DNS/DHCP software are the default. MikroTik CHR is introduced where RouterOS interoperability is useful.
5. **Resource awareness.** Prefer lightweight containers and network namespaces. Use full virtual machines only where technically necessary.
6. **Document reality.** Update the project status after every meaningful change. Proposed design is not the same as implemented and tested functionality.

## Host and virtualization

The project runs on the **main Windows PC**, not Nimbus.

| Layer | Planned implementation |
|---|---|
| Physical host | Windows 11 |
| Hypervisor | Hyper-V |
| Linux lab host | Ubuntu Server 24.04 LTS |
| Lab VM | Orbis |
| Container runtime | Docker Engine |
| Network lab orchestration | Containerlab |
| Primary routing stack | FRRouting |
| Optional RouterOS nodes | MikroTik CHR, subject to nested-KVM validation |
| Automation | Python, YAML, shell and PowerShell |
| Source of truth | This Git repository |

### Initial VM configuration

| Setting | Target |
|---|---|
| Hyper-V VM name | Orbis |
| Generation | 2 |
| vCPU | 12 |
| Memory | Dynamic; 4 GB startup, 2 GB minimum, 16 GB maximum |
| Virtual disk | 200 GB dynamically expanding VHDX |
| VM storage | E:\\Hyper-V\\Orbis |
| Guest OS | Ubuntu Server 24.04 LTS |
| Nested virtualization | Enabled in Hyper-V; guest KVM support still to be verified |

The VM has two network adapters during bootstrap:

- **Provisioning-WAN:** Hyper-V Default Switch, temporary package/image download access only.
- **Management:** Internal Hyper-V switch named Orbis-MGMT. Planned host address: 172.31.250.1/24; planned guest address: 172.31.250.2/24.

The provisioning adapter must be disconnected before normal isolated lab operation. The management network must not become a forwarding path to the physical network. See [the architecture document](docs/architecture.md).

## Intended simulated Internet

The eventual ecosystem will contain:

- Competing transit providers and regional ISPs, each with its own ASN and routing policy.
- eBGP between autonomous systems and OSPF inside selected provider networks.
- An Internet exchange with a route server and bilateral peering experiments.
- IPv4 and IPv6, customer addressing, NAT44 and CGNAT.
- Recursive and authoritative DNS with an internally operated root/delegation hierarchy.
- Residential, mobile, hosting and enterprise customer networks.
- Simulated bandwidth, latency, jitter, congestion and packet loss.
- Redundant links, route failures, convergence measurements and automated recovery tests.
- A virtual home network and a virtual CELLNET network, added only after the core Internet works.

All simulated addressing is lab-only. Initial allocations are documented in [the addressing plan](docs/addressing-plan.md).

## Repository map

- [docs/STATUS.md](docs/STATUS.md) — exact current implementation state and next actions.
- [docs/architecture.md](docs/architecture.md) — platform, network planes, topology and isolation design.
- [docs/addressing-plan.md](docs/addressing-plan.md) — private ASNs and synthetic address allocations.
- [docs/roadmap.md](docs/roadmap.md) — milestones and acceptance criteria.
- [AGENTS.md](AGENTS.md) — instructions for future contributors and AI-assisted sessions.

## Working agreement

**The repository is the durable project memory.** At the start of a new chat or work session, read README.md, docs/STATUS.md and the relevant design documents. Do not rely on an old chat summary when the repository has newer information.

After each milestone or meaningful configuration change:

1. Update docs/STATUS.md with what actually happened.
2. Record test commands and results.
3. Update the roadmap status.
4. Commit scripts and sanitized configuration.
5. Record unresolved questions instead of silently guessing.

Never commit credentials, private keys, production configurations containing secrets, customer data, or packet captures containing sensitive traffic.

## Current phase

**M0 — Foundation and isolation.** Ubuntu Server 24.04.5 LTS is installed on the Hyper-V VM. SSH currently works through the temporary Default Switch adapter. Next: configure and verify SSH MaxAuthTries 20, map the guest interfaces to Hyper-V switches by MAC address, establish the static Orbis-MGMT SSH path, and verify nested KVM and Dynamic Memory. See [current status](docs/STATUS.md).

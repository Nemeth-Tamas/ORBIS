# ORBIS

**A reproducible, isolated miniature Internet.**

ORBIS is a network-simulation project running on the main Windows PC. It models multiple autonomous systems, competing ISPs, transit and peering, an Internet exchange, dual-stack routing, DNS, residential and enterprise customers, traffic impairment, failures and recovery.

The objective is to operate a small but realistic Internet ecosystem—not merely a collection of disconnected networking exercises.

## Project principles

1. **Isolation first.** Simulated networks must never accidentally provide transit to or from the real Internet or physical home/CELLNET networks.
2. **Reproducibility.** Topologies, configuration, experiments and tests belong in Git.
3. **Incremental validation.** Every milestone has explicit acceptance tests.
4. **Open source first.** FRRouting, Linux networking, Containerlab and standard DNS/DHCP software are the defaults. MikroTik CHR is optional.
5. **Resource awareness.** Prefer lightweight containers and network namespaces. Use full virtual machines only where technically necessary.
6. **Document reality.** Proposed, configured, running, tested and verified are different states.

## Host platform

The project runs on the **main Windows PC**, not Nimbus.

| Layer | Implementation |
|---|---|
| Physical host | Windows 11 |
| Hypervisor | Hyper-V |
| Linux lab host | Ubuntu Server 24.04.5 LTS |
| VM | Orbis |
| Container runtime | Docker Engine 29.10.2 |
| Containerlab | 0.83.0 |
| Primary routing stack | FRRouting |
| Optional RouterOS nodes | MikroTik CHR, only if later needed |
| Source of truth | This Git repository |

### VM configuration

| Setting | Confirmed |
|---|---|
| Generation | 2 |
| vCPU | 12 |
| Dynamic memory | 2 GiB minimum, 4 GiB startup, 16 GiB maximum |
| Memory buffer / priority | 20% / 50 |
| Virtual disk | 200 GB dynamically expanding VHDX |
| Disk location | E:\Hyper-V\Orbis |
| Guest OS | Ubuntu Server 24.04.5 LTS |

The guest currently has approximately 1.8 GiB allocated at idle. Docker and Containerlab are installed; Docker's hello-world test passed. See [current status](docs/STATUS.md).

### Hyper-V network adapters

- **Provisioning-WAN:** Hyper-V Default Switch, temporary package/image downloads only. Disconnect before normal isolated experiments.
- **Management:** Internal Hyper-V switch Orbis-MGMT. Windows host 172.31.250.1/24; Ubuntu guest 172.31.250.2/24. No default gateway on the guest management interface.

Never bridge either adapter to the simulated data plane. Never enable Windows Internet Connection Sharing.

## First simulated Internet

The first committed topology is a dual-stack eBGP peering between:

~~~text
Customer A                 Customer B
198.18.16.10               198.18.32.10
     |                          |
     |                          |
NovaTel AS65101  ========  FiberLink AS65102
                  eBGP
             IPv4 + IPv6
~~~

Each ISP advertises only its own synthetic customer prefix using explicit inbound/outbound policy. The topology is configured in Git but has not yet been deployed or tested.

The management bridge is configured with IP masquerading disabled and external access disabled. This is not considered verified isolation until egress and host-forwarding tests pass.

## Intended simulated Internet

The eventual ecosystem will contain:
- Competing transit providers and regional ISPs, each with its own ASN and routing policy.
- eBGP between autonomous systems and OSPF inside provider networks.
- An Internet exchange with a route server and bilateral peering.
- IPv4 and IPv6, customer addressing, NAT44 and CGNAT.
- Recursive and authoritative DNS with an internally operated root/delegation hierarchy.
- Residential, mobile, hosting and enterprise customer networks.
- Simulated bandwidth, latency, jitter, congestion and packet loss.
- Redundant links, route failures, convergence measurements and automated recovery tests.
- Virtual home and CELLNET networks in a later phase.

All simulated addressing is lab-only. See [the addressing plan](docs/addressing-plan.md).

## Repository map

- [docs/STATUS.md](docs/STATUS.md) — exact current implementation state and next actions.
- [docs/architecture.md](docs/architecture.md) — platform, network planes, topology and isolation design.
- [docs/addressing-plan.md](docs/addressing-plan.md) — private ASNs and synthetic address allocations.
- [docs/roadmap.md](docs/roadmap.md) — milestones and acceptance criteria.
- [docs/experiments/001-two-as-ebgp.md](docs/experiments/001-two-as-ebgp.md) — first topology and acceptance tests.
- [topology/first-network.clab.yml](topology/first-network.clab.yml) — Containerlab topology.
- [configs/first-network](configs/first-network) — FRR startup configurations.
- [scripts](scripts) — image pull, deploy, test and destroy scripts.
- [AGENTS.md](AGENTS.md) — contributor and AI-assisted session instructions.

## Working agreement

**The repository is the durable project memory.** At the start of a new chat or work session, read README.md, docs/STATUS.md and the relevant design documents.

After each meaningful change:
1. Update docs/STATUS.md with what actually happened.
2. Record test commands and results.
3. Update roadmap status.
4. Commit scripts and sanitized configuration.
5. Record unresolved questions instead of silently guessing.

Never commit credentials, private keys, production configurations containing secrets, customer data or sensitive packet captures.

## Current phase

**M0 — Foundation and isolation; first two-AS topology configured.**

Next: grant notmikee Docker/Containerlab group access, pull the pinned images, deploy the NovaTel/FiberLink topology and verify dual-stack eBGP. Nested KVM is deferred because FRR runs directly in containers.

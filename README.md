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
7. **Keep the scope practical.** ORBIS is a personal learning lab, not a production network. Build enough isolation to prevent accidental Internet transit, then spend effort on networking experiments rather than exhaustive hardening or uptime engineering.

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
| Memory | Fixed 16 GiB; Hyper-V Dynamic Memory disabled |
| Virtual disk | 200 GB dynamically expanding VHDX |
| Disk location | E:\Hyper-V\Orbis |
| Guest OS | Ubuntu Server 24.04.5 LTS |

The fixed-memory configuration was verified after reboot. Ubuntu reported approximately 15 GiB total and 14 GiB available at idle; Docker reported 16,766,554,112 bytes of memory (approximately 15.62 GiB) and 12 CPUs. See current status in docs/STATUS.md.

### Hyper-V network adapters

- **Provisioning-WAN:** Hyper-V Default Switch, temporary package/image downloads only. Disconnect before normal isolated experiments.
- **Management:** Internal Hyper-V switch Orbis-MGMT. Windows host 172.31.250.1/24; Ubuntu guest 172.31.250.2/24. No default gateway on the guest management interface.

Never bridge either adapter to the simulated data plane. Never enable Windows Internet Connection Sharing.

## First simulated Internet

The first topology is a dual-stack eBGP peering between:

~~~text
Customer A                 Customer B
198.18.16.10               198.18.32.10
     |                          |
     |                          |
NovaTel AS65101  ========  FiberLink AS65102
                  eBGP
             IPv4 + IPv6
~~~

The first deployment has passed its functional acceptance checks:

- All four IPv4/IPv6 eBGP sessions are Established.
- Each ISP has installed the other ISP's IPv4 and IPv6 customer prefixes.
- Both customers can reach each other over IPv4 and IPv6, with 0% packet loss in the recorded three-packet tests.
- IPv4 and IPv6 traceroutes show the customer gateway, inter-AS link and remote customer.
- Neither ISP has a default route.
- Neither customer can reach the public IPv4/IPv6 test addresses through its ISP.

The persistent host-forwarding policy is installed and enabled on Orbis. The expanded acceptance suite passed: IPv4 and IPv6 DOCKER-USER rules were verified, both customer containers failed forced IPv4 attempts to use the Ubuntu host as an Internet gateway, and the IPv4 DROP counter increased from 0 to 2 packets. The complete dual-stack BGP/customer suite also passed. Restarting Docker subsequently caused the systemd service to run again, reinstall the policy, and leave both IPv4 and IPv6 DOCKER-USER jumps present.

**Core isolation acceptance for this personal lab is complete.** This is not a production security audit: host-local INPUT, exhaustive Windows/Hyper-V hardening, forced IPv6 forwarding (disabled in the guest), and a separate disconnected-WAN test are outside the current scope. Revisit those boundaries only if ORBIS is later connected to real home/CELLNET networks or its threat model changes.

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

All simulated addressing is lab-only. See the addressing plan in docs/addressing-plan.md.

## Repository map

- docs/STATUS.md — exact current implementation state and next actions.
- docs/architecture.md — platform, network planes, topology and isolation design.
- docs/addressing-plan.md — private ASNs and synthetic address allocations.
- docs/roadmap.md — milestones and acceptance criteria.
- docs/experiments/001-two-as-ebgp.md — first topology and acceptance tests.
- docs/security/host-isolation.md — host forwarding policy, evidence and remaining security gates.
- topology/first-network.clab.yml — Containerlab topology (maintained by the user).
- configs/first-network — FRR startup configurations.
- scripts — image pull, deploy, test, host isolation and destroy scripts.
- systemd/orbis-host-isolation.service — boot-time host forwarding policy.
- AGENTS.md — contributor and AI-assisted session instructions.

## Working agreement

**The repository is the durable project memory.** At the start of a new chat or work session, read README.md, docs/STATUS.md and the relevant design documents.

The default development workflow is VS Code Remote SSH. The user prefers to author/type topology YAML personally; the assistant should not modify topology/ unless explicitly asked. When the user explicitly asks for GitHub-side work, the assistant may edit supporting scripts, tests and documentation directly on the repository.

After each meaningful change:
1. Update docs/STATUS.md with what actually happened.
2. Record test commands and results.
3. Update roadmap status.
4. Commit scripts and sanitized configuration.
5. Record unresolved questions instead of silently guessing.

Never commit credentials, private keys, production configurations containing secrets, customer data or sensitive packet captures.

## Current phase

**M0 — Foundation and practical isolation: passed. M1 — First two-AS Internet: passed.**

Next: M2 — add internal routers and OSPF inside NovaTel and FiberLink. Nested KVM remains deferred because FRR runs directly in containers.

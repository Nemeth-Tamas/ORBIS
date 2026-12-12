# ORBIS roadmap

Milestones are sequential unless a dependency is documented. A milestone is complete only when its acceptance criteria have been tested and the result recorded in docs/STATUS.md.

Status vocabulary: **Not started**, **In progress**, **Deferred**, **Blocked**, **Passed**.

## M0 — Host foundation and practical isolation

**Status: Passed.**

- Main Windows PC, Hyper-V and Ubuntu Server 24.04.5 Orbis VM.
- 12 vCPU, fixed 16 GiB RAM and dynamically expanding 200 GB VHDX on E:.
- Docker Engine and Containerlab installed.
- Management SSH access established.
- Practical Docker forwarding isolation policy installed and verified for the existing Containerlab lab.
- No production-style security audit is required for this personal learning environment.

## M1 — Containerlab dual-stack proof of concept

**Status: Passed. Retained as a reference implementation.**

- NovaTel AS65101 and FiberLink AS65102.
- Dual-stack eBGP.
- One synthetic customer LAN behind each ISP.
- Four IPv4/IPv6 BGP sessions Established.
- Remote customer routes installed on both routers.
- Bidirectional customer reachability and IPv4/IPv6 traceroutes passed.
- No public egress through the simulated ISPs.
- Persistent host-forwarding isolation policy passed its practical test and Docker-restart reapplication check.

See docs/experiments/001-two-as-ebgp.md.

## M2 — GNS3 multi-vendor foundation

**Status: In progress. All four initial devices boot and their consoles are accessible. No inter-router links or ORBIS routing configuration yet.**

| Step | Work | Status | Acceptance |
|---|---|---|---|
| M2.1 | Import and boot one device from each selected platform | Passed | Cisco 7200, CSR1000v, MikroTik CHR and FRR all boot; console access works |
| M2.2 | Record GNS3 version, compute backend, project name/path and resource placement | Not started | GUI and compute roles are understood; project can be reopened |
| M2.3 | Save the baseline GNS3 project and document appliance/image metadata | Not started | Project metadata and sanitized documentation are stored without proprietary image binaries |
| M2.4 | Inspect interface names and connect the four routers in a chain | Not started | Three intended point-to-point links show up in the GNS3 canvas and on devices |
| M2.5 | Allocate and configure IPv4/IPv6 point-to-point addressing | Not started | Each link has unique, non-overlapping IPv4 and IPv6 addressing |
| M2.6 | Configure cross-vendor eBGP one adjacency at a time | Not started | All three eBGP sessions establish and exchange only intended test prefixes |
| M2.7 | Verify end-to-end routing and a simple link-failure experiment | Not started | Expected routes and path are observed; withdrawing one link removes/replaces the expected route |

Temporary first-test mapping:

| Device | Temporary role | Proposed ASN |
|---|---|---:|
| Cisco 7200 | Titan Transit | 65001 |
| Cisco CSR1000v | FiberLink | 65102 |
| MikroTik CHR | NovaTel | 65101 |
| FRRouting | AtlasNet | 65002 |

The first chain is an interoperability exercise. Final commercial relationships, transit policies and peering topology are not yet fixed.

## M3 — Interior routing

**Status: Not started.**

- Add internal routers or loopbacks where useful.
- Configure OSPFv2 and OSPFv3 inside provider ASes.
- Advertise infrastructure and customer routes appropriately.
- Compare connected/static and dynamic interior routing.
- Introduce one simple internal path failure and observe convergence.

## M4 — Competing transit and routing policy

**Status: Not started.**

- Establish Titan Transit AS65001 and AtlasNet AS65002 as independent upstream providers in the logical design.
- Add additional regional ISP links as needed.
- Implement local preference, AS-path prepending, MED and BGP communities.
- Test primary/backup transit and route withdrawal.
- Experiment with route leaks and prevention in the isolated lab.

## M5 — Internet exchange

**Status: Not started.**

- Build an IXP Layer-2 peering fabric.
- Add Atlas-IX route server AS65500.
- Establish member sessions and route-server policy.
- Add bilateral peering.
- Verify that the route server is not a transit forwarding hop.

## M6 — Customer access, NAT and CGNAT

**Status: Not started.**

- Add residential and enterprise access networks.
- Implement DHCP and customer separation.
- Add NAT44 and shared CGNAT pools.
- Test subscriber separation and port exhaustion.
- Establish dual-stack customer access.

## M7 — Independent DNS

**Status: Not started.**

- Deploy authoritative and recursive DNS.
- Build an internal root and delegated test hierarchy.
- Verify resolution without public root or resolver dependencies.
- Add reverse DNS, caching and TTL experiments.
- Later: DNSSEC, redundancy and resolver-failure scenarios.

## M8 — Hosting and applications

**Status: Not started.**

- Deploy web, API and other synthetic services.
- Test application reachability across AS boundaries.
- Add simple health checks and end-to-end measurements.

## M9 — Traffic engineering and impairment

**Status: Not started.**

- Configure delay, jitter, bandwidth limits, queueing and packet loss.
- Generate background traffic and observe congestion.
- Compare routing health with application performance.
- Validate impairments with measurements.

## M10 — Repeatable fault experiments

**Status: Not started.**

- Define small, repeatable experiment scenarios.
- Automate link failures and route changes only after the manual experiment is understood.
- Collect packet loss, RTT and BGP convergence.
- Generate concise experiment notes.

## M11 — Virtual home and CELLNET

**Status: Not started.**

- Model a sanitized virtual home network.
- Model a sanitized logical CELLNET network.
- Add WireGuard as a controlled customer scenario if useful.
- Test dual-WAN failover, VLANs, DNS and firewall policy.
- Do not connect production networks without a separate, explicitly approved design.

## M12 — Observability and routing security

**Status: Not started.**

- Add lightweight routing/service monitoring.
- Add BMP/BGP collection where useful.
- Add RPKI and origin validation.
- Experiment with invalid announcements and route leaks inside ORBIS.

## M13 — Scale and reproducibility

**Status: Not started.**

- Increase node count gradually.
- Measure host CPU, RAM and disk I/O.
- Record practical scale limits.
- Keep baseline projects and experiments reproducible.

## Definition of done

1. The topology/configuration for the milestone is saved.
2. The user understands the commands and changes made.
3. The acceptance test is repeatable and its actual result is recorded.
4. Known limitations and the next step are documented.
5. docs/STATUS.md and this roadmap are updated.

A milestone does not require production-grade hardening or elaborate automation unless the experiment itself is about those topics.

# ORBIS roadmap

Milestones are sequential unless a dependency is explicitly documented. A milestone is complete only when its acceptance criteria have been tested and the result recorded in docs/STATUS.md.

Status vocabulary: **Not started**, **In progress**, **Blocked**, **Passed**.

## M0 — Foundation and isolation

**Current status: In progress**

| Sub-step | Work | Status | Acceptance criteria |
|---|---|---|---|
| M0.1 | Create Hyper-V VM | Passed | Generation 2, 12 vCPU, dynamic memory (2/4/16 GiB), buffer/priority and dynamically expanding VHDX verified |
| M0.2 | Install Ubuntu Server 24.04 | Passed | Ubuntu Server 24.04.5 boots cleanly and guest sees expected CPU and disk |
| M0.3 | Configure management networking and SSH | Passed | Windows reaches guest over Orbis-MGMT; guest management interface has no gateway; SSH login tested |
| M0.4 | Baseline guest and memory tests | In progress | Idle/resource baseline, live balloon behavior and controlled memory observations recorded |
| M0.5 | Verify nested virtualization | Not started | KVM acceleration tested; CHR feasibility recorded |
| M0.6 | Install Docker and Containerlab | Not started | Versions pinned; basic Containerlab deployment succeeds |
| M0.7 | Establish repository tooling | Not started | Inventory, topology, test and experiment directory structure established |
| M0.8 | Prove isolation | Not started | No simulated IPv4/IPv6 egress to real networks; management still works |

## M1 — First routed network

**Status: Not started**

Topology: host1 — r1 — r2 — host2.

Acceptance criteria:
- IPv4 and IPv6 addresses configured.
- Both routers forward traffic.
- Endpoints communicate only through the routers.
- Ping, traceroute and packet capture confirm the expected path.
- A repeatable deployment and teardown work.
- CPU and memory consumption are recorded.

## M2 — Interior routing and redundancy

**Status: Not started**

- Add a third router and redundant path.
- Configure OSPFv2 and OSPFv3.
- Test adjacency, route installation and convergence.
- Inject a link failure and verify alternate-path recovery.
- Record convergence time and packet loss.

## M3 — Autonomous systems and eBGP

**Status: Not started**

- Introduce separate ASNs and provider-owned prefixes.
- Establish eBGP sessions.
- Validate AS_PATH and next-hop behavior.
- Add prefix filters, route maps and basic customer/provider policy.
- Verify that routes are not unintentionally re-advertised.

## M4 — Competing transit providers

**Status: Not started**

- Connect an ISP to two transit providers.
- Implement local preference and primary/backup transit.
- Fail one transit link and verify reachability over the other.
- Test route withdrawal and restoration.

## M5 — Internet exchange

**Status: Not started**

- Build an IXP Layer 2 peering fabric.
- Add an IXP route server.
- Establish member sessions and route-server policy.
- Add bilateral peering as a separate experiment.
- Verify that the route server is not a transit forwarding hop.

## M6 — Customer access, NAT and CGNAT

**Status: Not started**

- Add residential and enterprise access networks.
- Implement DHCP and customer isolation.
- Add NAT44 and shared CGNAT address pools.
- Test port exhaustion and subscriber separation.
- Establish dual-stack customer access.

## M7 — Independent DNS

**Status: Not started**

- Deploy authoritative and recursive DNS.
- Build an internal root and delegated test hierarchy.
- Verify resolution without public root or resolver dependencies.
- Add reverse DNS, caching and TTL tests.
- Later: DNSSEC, redundancy and resolver failure scenarios.

## M8 — Hosting and applications

**Status: Not started**

- Deploy web, API, mail-like test services and CDN/content nodes.
- Test application reachability across AS boundaries.
- Add service health checks and end-to-end measurements.

## M9 — Traffic engineering and impairment

**Status: Not started**

- Configure delay, jitter, bandwidth limits, queueing and packet loss.
- Generate background traffic and congestion.
- Compare routing health with application performance.
- Validate configured impairments with measurements.

## M10 — Automated fault-injection engine

**Status: Not started**

- Define repeatable YAML experiment scenarios.
- Automate link failures, router shutdowns and route changes.
- Collect packet loss, RTT, BGP convergence and application availability.
- Generate experiment reports and enforce assertions.

## M11 — MikroTik interoperability

**Status: Not started; depends on M0 KVM validation**

- Introduce MikroTik CHR.
- Verify RouterOS/FRR BGP and OSPF interoperability.
- Test NAT, firewalling and VLAN scenarios.
- Document licensing and throughput limitations.

## M12 — Virtual home and CELLNET

**Status: Not started**

- Model a virtual home network.
- Model a sanitized logical CELLNET network.
- Add WireGuard connectivity as a controlled customer scenario.
- Test dual-WAN failover, VLANs, DNS and firewall policy.
- Do not connect production networks without a separate safety review.

## M13 — Observability and routing security

**Status: Not started**

- Add routing and service monitoring.
- Add BMP/BGP collection where useful.
- Add RPKI validation and origin validation.
- Experiment with route leaks, hijacks and invalid announcements inside the isolated lab.

## M14 — Scale and reproducibility

**Status: Not started**

- Increase node count gradually.
- Measure CPU, RAM, disk I/O and forwarding performance.
- Establish reproducible baseline deployments.
- Document practical scale limits on the host.

## Definition of done for every milestone

1. Configuration and topology are committed.
2. Acceptance tests are repeatable.
3. Actual results are recorded; failed tests are not hidden.
4. Resource consumption and relevant convergence measurements are recorded.
5. docs/STATUS.md and this roadmap are updated.
6. Known limitations and next steps are documented.

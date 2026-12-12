# ORBIS roadmap

Milestones are sequential unless a dependency is explicitly documented. A milestone is complete only when its acceptance criteria have been tested and the result recorded in docs/STATUS.md.

Status vocabulary: **Not started**, **In progress**, **Deferred**, **Blocked**, **Passed**.

## M0 — Foundation and isolation

**Current status: Foundation passed; isolation acceptance still in progress.**

| Sub-step | Work | Status | Acceptance criteria |
|---|---|---|---|
| M0.1 | Create Hyper-V VM | Passed | Generation 2, 12 vCPU, fixed 16 GiB RAM and dynamically expanding VHDX verified |
| M0.2 | Install Ubuntu Server 24.04 | Passed | Ubuntu Server 24.04.5 boots cleanly |
| M0.3 | Configure management networking and SSH | Passed | Windows reaches guest over Orbis-MGMT; no guest management gateway; SSH login tested |
| M0.4 | Capture resource baseline | Passed | CPU, fixed guest-visible RAM, swap, storage and relevant kernel modules recorded |
| M0.5 | Verify nested KVM for CHR | Deferred | Not required for FRR/container-based mini-Internet; revisit only if a VM-based appliance is needed |
| M0.6 | Install Docker and Containerlab | Passed | Docker and Containerlab installed; hello-world passed; non-root docker/clab_admins access verified |
| M0.7 | Deploy and validate first topology | Passed | Four nodes deployed; all four dual-stack eBGP sessions Established; remote prefixes installed; bidirectional IPv4/IPv6 customer reachability and path traces pass |
| M0.8 | Prove lab isolation | In progress | Persistent dual-stack DOCKER-USER policy installed and enabled; rules verified; forced IPv4 host-gateway probes from both customers blocked (DROP counter 0 → 2); Docker-restart/reboot persistence, host-local services, Windows/Hyper-V and disconnected-WAN checks remain |



## M1 — First two-AS Internet

**Status: Functional acceptance passed; final host and Windows isolation gate pending.**

- NovaTel AS65101 and FiberLink AS65102.
- Dual-stack eBGP over a point-to-point interconnect.
- One synthetic customer LAN behind each ISP.
- Explicit prefix filters and route maps; each ISP advertises only its own customer prefix.
- Bidirectional IPv4 and IPv6 reachability between customers.
- Traceroute confirms the two-router path.
- No public IPv4 or IPv6 egress from customer nodes.
- One-command deployment, testing and teardown.
- Host forwarding policy applied from DOCKER-USER for IPv4 and IPv6.
- Persistent systemd policy and forced host-egress acceptance test.

## M2 — Interior routing and redundancy

**Status: Not started**

- Add internal routers to each ISP.
- Configure OSPFv2 and OSPFv3 inside provider ASes.
- Add redundant internal paths.
- Inject link/router failures and measure convergence and packet loss.
- Verify that internal routes and BGP advertisements recover correctly.

## M3 — Competing transit providers

**Status: Not started**

- Add Titan Transit AS65001 and AtlasNet AS65002.
- Connect ISPs to one or both transit providers.
- Implement local preference, AS-path policy, communities and primary/backup transit.
- Fail one transit link and verify reachability over the alternate.
- Test route withdrawal, restoration and leak prevention.

## M4 — Internet exchange

**Status: Not started**

- Build an IXP Layer 2 peering fabric.
- Add Atlas-IX route server AS65500.
- Establish member sessions and route-server policy.
- Add bilateral peering.
- Verify the route server is not a transit forwarding hop.

## M5 — Customer access, NAT and CGNAT

**Status: Not started**

- Add residential and enterprise access networks.
- Implement DHCP and customer isolation.
- Add NAT44 and shared CGNAT pools.
- Test port exhaustion and subscriber separation.
- Establish dual-stack customer access.

## M6 — Independent DNS

**Status: Not started**

- Deploy authoritative and recursive DNS.
- Build an internal root and delegated test hierarchy.
- Verify resolution without public root or resolver dependencies.
- Add reverse DNS, caching and TTL tests.
- Later: DNSSEC, redundancy and resolver-failure scenarios.

## M7 — Hosting and applications

**Status: Not started**

- Deploy web, API, mail-like test services and CDN/content nodes.
- Test application reachability across AS boundaries.
- Add health checks and end-to-end measurements.

## M8 — Traffic engineering and impairment

**Status: Not started**

- Configure delay, jitter, bandwidth limits, queueing and packet loss.
- Generate background traffic and congestion.
- Compare routing health with application performance.
- Validate impairments with measurements.

## M9 — Automated fault-injection engine

**Status: Not started**

- Define repeatable YAML experiment scenarios.
- Automate link failures, router shutdowns and route changes.
- Collect packet loss, RTT, BGP convergence and application availability.
- Generate experiment reports and assertions.

## M10 — MikroTik interoperability

**Status: Deferred until needed**

- Revisit nested KVM feasibility.
- Introduce MikroTik CHR only when a RouterOS-specific experiment justifies it.
- Verify RouterOS/FRR BGP and OSPF interoperability.
- Test NAT, firewalling and VLAN scenarios.
- Document licensing and throughput limitations.

## M11 — Virtual home and CELLNET

**Status: Not started**

- Model a sanitized virtual home network.
- Model a sanitized logical CELLNET network.
- Add WireGuard as a controlled customer scenario.
- Test dual-WAN failover, VLANs, DNS and firewall policy.
- Do not connect production networks without a separate safety review.

## M12 — Observability and routing security

**Status: Not started**

- Add routing and service monitoring.
- Add BMP/BGP collection where useful.
- Add RPKI and origin validation.
- Experiment with route leaks, hijacks and invalid announcements inside the isolated lab.

## M13 — Scale and reproducibility

**Status: Not started**

- Increase node count gradually.
- Measure CPU, RAM, disk I/O and forwarding performance.
- Establish reproducible baseline deployments.
- Document practical scale limits on the host.

## Definition of done for every milestone

1. Configuration and topology are committed.
2. Acceptance tests are repeatable.
3. Actual results are recorded; failed tests are not hidden.
4. Resource use and relevant convergence measurements are recorded.
5. docs/STATUS.md and this roadmap are updated.
6. Known limitations and next steps are documented.

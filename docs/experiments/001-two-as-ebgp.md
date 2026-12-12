# Experiment 001 — First two-AS Internet (Containerlab)

**State: Passed.** This is the completed Containerlab proof of concept and remains as a reproducible reference. The active interactive multi-vendor lab is now tracked in docs/STATUS.md and docs/handover/2026-12-12-gns3-multivendor.md.

## Objective

Create the first useful ORBIS Internet: two independent ISP autonomous systems exchange customer routes over dual-stack eBGP. A synthetic customer behind each ISP must reach the other customer through the two routers.

## Topology

~~~text
Customer A                                      Customer B
NovaTel LAN                                     FiberLink LAN
198.18.16.10/24                                 198.18.32.10/24
2001:db8:101:1::10/64                           2001:db8:102:1::10/64
       |                                               |
  +----------+       dual-stack eBGP               +----------+
  | NovaTel  |=====================================| FiberLink|
  | AS65101  |                                     | AS65102  |
  +----------+                                     +----------+
  Router ID: 10.255.1.1                            Router ID: 10.255.2.1
~~~

The routers use the same point-to-point link for IPv4 and IPv6 BGP sessions:
- IPv4: 10.0.12.0/31 (NovaTel .0, FiberLink .1).
- IPv6: 2001:db8:12::/127 (NovaTel ::, FiberLink ::1).

## Routing policy

- NovaTel originates 198.18.16.0/24 and 2001:db8:101:1::/64.
- FiberLink originates 198.18.32.0/24 and 2001:db8:102:1::/64.
- Each router imports only the other ISP's two customer prefixes.
- Each router exports only its own customer prefixes.
- No default route is originated or accepted.
- The customer endpoints use their local ISP router as the IPv4 and IPv6 default gateway.

This deliberately starts with bilateral ISP peering, not transit. Transit providers and the IXP are later milestones.

## Deployment and verification record

**Date:** 2026-12-12  
**Containerlab:** 0.83.0  
**Result:** Deployment and functional acceptance passed.

The first attempt failed during topology validation because startup-config paths pointed to topology/configs, which does not exist. The topology was corrected to use ../configs/first-network/... paths relative to the topology file's directory. The next deployment created all four containers and all three data-plane links successfully.

Observed management addresses and states from containerlab inspect:

| Node | Management IPv4 | Observed state |
|---|---:|---|
| customer-fiberlink | 172.31.251.2 | Running, healthy |
| customer-novatel | 172.31.251.3 | Running, healthy |
| fiberlink | 172.31.251.4 | Running |
| novatel | 172.31.251.5 | Running |

Containerlab reported these links created:
- customer-novatel:eth1 ↔ novatel:eth1
- novatel:eth2 ↔ fiberlink:eth2
- fiberlink:eth1 ↔ customer-fiberlink:eth1

All four IPv4/IPv6 eBGP sessions reached Established. Each ISP installed the remote customer's IPv4 and IPv6 prefix. Both customers passed bidirectional three-packet IPv4 and IPv6 pings with 0% packet loss. Traceroutes showed the customer gateway, inter-AS peer and remote customer. Neither ISP had a default route, and public IPv4/IPv6 egress tests through the ISP routers failed.

## Practical isolation result

- All data-plane links were Containerlab veth pairs inside the Orbis Ubuntu VM.
- The Containerlab management bridge used 172.31.251.0/24, with IP masquerading disabled and Containerlab external access disabled.
- A persistent IPv4/IPv6 DOCKER-USER forwarding policy was installed by scripts/install-host-isolation.sh and orbis-host-isolation.service.
- The expanded acceptance suite verified both address-family policy hooks and forced both customers to route 1.1.1.1/32 via the Ubuntu host. Both probes failed as intended and the IPv4 DROP counter increased from 0 to 2 packets.
- After sudo systemctl restart docker, the service ran again, rediscovered the Containerlab management bridge and reinstalled the IPv4/IPv6 rules. Both DOCKER-USER jump checks succeeded.
- The complete dual-stack BGP/customer suite passed after the isolation policy was installed.

This is practical isolation for the current personal learning lab, not a production security audit. The policy blocks routed forwarding through the protected management bridge; it does not filter same-bridge Layer-2 traffic or host-local INPUT/OUTPUT. Revisit those boundaries only if the topology changes or real home/CELLNET networks are deliberately attached.

## Images

- FRR: quay.io/frrouting/frr:containerlab-10.7.1
- Customer endpoints: wbitt/network-multitool:3.24.4

The user confirmed both images were pulled. Immutable RepoDigests were not recorded.

## Commands

From the repository root on Orbis:

~~~bash
bash scripts/pull-first-network-images.sh
bash scripts/deploy-first-network.sh
bash scripts/install-host-isolation.sh
bash scripts/test-first-network.sh
bash scripts/destroy-first-network.sh
~~~

## Acceptance criteria

| # | Acceptance criterion | Result |
|---:|---|---|
| 1 | All four containers are running; customer endpoints become healthy | Passed |
| 2 | NovaTel's IPv4 and IPv6 BGP sessions to FiberLink are Established | Passed |
| 3 | Each ISP learns and installs the other ISP's exact customer IPv4 and IPv6 prefixes | Passed |
| 4 | Customer A reaches Customer B over IPv4 and IPv6 | Passed; 0% loss in recorded tests |
| 5 | Customer B reaches Customer A over IPv4 and IPv6 | Passed; 0% loss in recorded tests |
| 6 | Traceroute shows the two-ISP path | Passed for IPv4 and IPv6 |
| 7 | Neither ISP router has an IPv4 or IPv6 default route | Passed |
| 8 | Customer nodes cannot reach public IPv4 or IPv6 test destinations through their ISP | Passed |
| 9 | Practical host-forwarding isolation for the Containerlab management bridge | Passed; forced IPv4 host-gateway probes blocked from both customers and policy reapplied after Docker restart |

## Relationship to the current project

This experiment is complete and retained as the first working Internet baseline. The next learning phase uses GNS3 to bring Cisco 7200, Cisco CSR1000v, MikroTik CHR and FRRouting together in one interactive multi-vendor topology. See docs/STATUS.md and the latest handover.

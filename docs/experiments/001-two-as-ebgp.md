# Experiment 001 — First two-AS Internet

**State: Functional and host-forwarding acceptance passed; Windows and remaining isolation gates in progress.**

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

## Deployment record

**Date:** 2026-12-12  
**Containerlab:** 0.83.0  
**Result:** Initial deployment successful.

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

The container startup and link creation are verified. All four IPv4/IPv6 eBGP sessions reached Established. Each ISP installed the remote customer's IPv4 and IPv6 prefix. Both customers passed bidirectional three-packet IPv4 and IPv6 pings with 0% packet loss. Traceroutes showed the customer gateway, inter-AS peer and remote customer. Neither ISP had a default route, and public IPv4/IPv6 egress tests through the ISP routers failed.

## Isolation design

- All data-plane links are Containerlab veth pairs inside the Orbis Ubuntu VM.
- No data-plane link attaches to a physical or external Hyper-V switch.
- Containerlab management bridge: 172.31.251.0/24.
- Management bridge IP masquerading is disabled.
- Containerlab external-access is disabled.
- The FRR containerlab image removes its management-interface default routes.
- Customer nodes use their ISP as the default gateway; the ISP routers have no default route.

The Ubuntu host has IPv4 forwarding enabled for Docker, while IPv6 forwarding is disabled. Docker's FORWARD chain accepted traffic originating on the management bridge, so a separate DOCKER-USER policy is required. The initial manual IPv4/IPv6 DROP rules blocked a forced route from the NovaTel customer via 172.31.251.1 to 1.1.1.1; the IPv4 DROP counter increased by 3 packets / 252 bytes.

The persistent implementation has now been installed on Orbis through scripts/install-host-isolation.sh. The systemd service is enabled, and its startup log confirms successful installation of the IPv4 and IPv6 rules. The expanded scripts/test-first-network.sh run passed the complete dual-stack BGP/customer suite, verified both address-family rule sets and systemd enablement, and forced both customers to route 1.1.1.1/32 via 172.31.251.1. Both probes failed as intended; the IPv4 DROP counter increased from 0 to 2 packets. The temporary routes were removed.

Host-forwarding acceptance for this tested IPv4 path is passed. Docker-restart/guest-reboot persistence, IPv6 forced-forwarding behavior, host-local INPUT, Windows/Hyper-V and disconnected-WAN checks remain open.

## Images

- FRR: quay.io/frrouting/frr:containerlab-10.7.1
- Customer endpoints: wbitt/network-multitool:3.24.4

The user confirmed both images have been pulled. Their immutable RepoDigests still need to be recorded in docs/STATUS.md.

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

| # | Acceptance criterion | Current state |
|---:|---|---|
| 1 | All four containers are running; customer endpoints become healthy | Passed |
| 2 | NovaTel's IPv4 and IPv6 BGP sessions to FiberLink are Established | Passed |
| 3 | Each ISP learns and installs the other ISP's exact customer IPv4 and IPv6 prefixes | Passed |
| 4 | Customer A reaches Customer B over IPv4 and IPv6 | Passed; 0% loss in recorded tests |
| 5 | Customer B reaches Customer A over IPv4 and IPv6 | Passed; 0% loss in recorded tests |
| 6 | Traceroute shows the two-ISP path | Passed for IPv4 and IPv6 |
| 7 | Neither ISP router has an IPv4 or IPv6 default route | Passed |
| 8 | Customer nodes cannot reach public IPv4 or IPv6 test destinations through their ISP | Passed |
| 9 | No forwarding path exists from the lab/management planes to Provisioning-WAN or the physical network | In progress; persistent policy installed and enabled, IPv4 bypass blocked from both customers; restart/reboot, host-local, Windows and disconnected-WAN gates pending |

## Expected next experiment

After this experiment passes, add an internal router to each ISP and move from directly connected customer prefixes to OSPFv2/OSPFv3 inside each AS. Then add Titan Transit and AtlasNet as upstream providers and test BGP preference/failover.

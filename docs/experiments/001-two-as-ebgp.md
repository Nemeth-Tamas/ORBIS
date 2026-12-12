# Experiment 001 — First two-AS Internet

**State: Configured; deployment and tests pending.**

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

## Isolation design

- All data-plane links are Containerlab veth pairs inside the Orbis Ubuntu VM.
- No data-plane link attaches to a physical or external Hyper-V switch.
- Containerlab management bridge: 172.31.251.0/24.
- Management bridge IP masquerading is disabled.
- Containerlab external-access is disabled.
- The FRR containerlab image removes its management-interface default routes.
- Customer nodes use their ISP as the default gateway; the ISP routers have no default route.

These controls are configuration, not proof. Verify customer IPv4/IPv6 public egress fails, audit the Ubuntu host's forwarding and Docker firewall rules, disconnect Provisioning-WAN, and repeat the tests before declaring isolation complete.

## Images

- FRR: quay.io/frrouting/frr:containerlab-10.7.1
- Customer endpoints: wbitt/network-multitool:3.24.4

Both tags are version-pinned. Record their immutable RepoDigests in docs/STATUS.md after pulling them.

## Commands

From the repository root on Orbis:

~~~bash
bash scripts/pull-first-network-images.sh
bash scripts/deploy-first-network.sh
bash scripts/test-first-network.sh
bash scripts/destroy-first-network.sh
~~~

## Acceptance criteria

1. All four containers are running.
2. NovaTel's IPv4 and IPv6 BGP sessions to FiberLink are Established.
3. Each ISP learns the other ISP's exact customer IPv4 and IPv6 prefixes.
4. Customer A reaches Customer B over IPv4 and IPv6.
5. Customer B reaches Customer A over IPv4 and IPv6.
6. Traceroute shows the traffic crossing the two ISP routers.
7. Neither ISP router has an IPv4 or IPv6 default route.
8. Customer nodes cannot reach public IPv4 or IPv6 test destinations.
9. No forwarding path exists from the lab/management planes to Provisioning-WAN or the physical network.

## Expected next experiment

Add an internal router to each ISP and move from directly connected customer prefixes to OSPFv2/OSPFv3 inside each AS. Then add Titan Transit and AtlasNet as upstream providers and test BGP preference/failover.

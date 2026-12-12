# ORBIS addressing and ASN plan

**Status: proposed initial allocation.** These addresses are for the isolated ORBIS simulation only. They are not real public allocations and must never be advertised outside the lab.

## 1. Address-space policy

| Purpose | Range | Notes |
|---|---|---|
| Synthetic public-like IPv4 | 198.18.0.0/15 | Benchmarking range; used only inside ORBIS |
| Synthetic global-like IPv6 | 2001:db8::/32 | Documentation prefix; used only inside ORBIS |
| CGNAT subscriber space | 100.64.0.0/10 | Shared address space |
| Operator loopbacks and infrastructure | 10.0.0.0/8 | Subdivide by operator and function |
| Internal infrastructure | 172.16.0.0/12 | Management/service segments inside simulated operators |
| Customer private IPv4 | 192.168.0.0/16 | Residential and small-office LANs |
| IPv6 ULA | fd00::/8 | Internal-only IPv6 networks |

The synthetic public-like ranges are intentionally non-global. Routing policy and isolation tests must prevent them from leaking to real interfaces.

## 2. Autonomous systems

All ASNs below are in the private-use 16-bit ASN range.

| ASN | Operator | Role |
|---:|---|---|
| 65001 | Titan Transit | Backbone and IP transit |
| 65002 | AtlasNet | Competing backbone and IP transit |
| 65101 | NovaTel | Residential and business ISP |
| 65102 | FiberLink | Competing fiber ISP |
| 65103 | AirWave | Wireless/mobile ISP |
| 65201 | CloudCore | Hosting and cloud provider |
| 65202 | StreamNet | Content and CDN provider |
| 65301 | Atlas Registry | Simulated registry and DNS infrastructure |
| 65401 | EnterpriseNet | Multihomed enterprise customer |
| 65402 | CELLNET | Future virtual CELLNET network |
| 65500 | Atlas-IX route server | IXP route-server ASN |

The IXP switching fabric itself is Layer 2. The route server has its own ASN and is not intended to be a transit router.

## 3. Initial prefix reservations

| Operator | IPv4 reservation | IPv6 reservation |
|---|---|---|
| Titan Transit | 198.18.0.0/24 | 2001:db8:1::/48 |
| AtlasNet | 198.18.1.0/24 | 2001:db8:2::/48 |
| NovaTel | 198.18.16.0/20 | 2001:db8:101::/48 |
| FiberLink | 198.18.32.0/20 | 2001:db8:102::/48 |
| AirWave | 198.18.48.0/20 | 2001:db8:103::/48 |
| CloudCore | 198.19.0.0/20 | 2001:db8:201::/48 |
| StreamNet | 198.19.16.0/20 | 2001:db8:202::/48 |
| EnterpriseNet | 198.19.128.0/24 | 2001:db8:401::/48 |
| CELLNET | 198.19.129.0/24 | 2001:db8:402::/48 |
| Atlas Registry | 198.19.254.0/24 | 2001:db8:fffe::/48 |
| Atlas-IX | 198.19.255.0/24 | 2001:db8:ffff::/48 |

These are aggregate reservations, not a final interface-level addressing scheme. More specific allocations for loopbacks, point-to-point links, peering LANs, customer pools, DNS and services will be maintained in machine-readable inventory files before topology expansion.

## 4. First topology: NovaTel and FiberLink

| Segment | IPv4 | IPv6 | Endpoints |
|---|---|---|---|
| Containerlab management bridge | 172.31.251.0/24 | None initially | Container control plane only; no masquerade |
| NovaTel customer LAN | 198.18.16.0/24 | 2001:db8:101:1::/64 | NovaTel .1 / ::1; customer .10 / ::10 |
| FiberLink customer LAN | 198.18.32.0/24 | 2001:db8:102:1::/64 | FiberLink .1 / ::1; customer .10 / ::10 |
| NovaTel–FiberLink eBGP link | 10.0.12.0/31 | 2001:db8:12::/127 | NovaTel .0 / ::; FiberLink .1 / ::1 |

Router IDs:
- NovaTel: 10.255.1.1
- FiberLink: 10.255.2.1

The two providers peer using both IPv4 and IPv6 neighbor sessions over the same point-to-point link. Each provider imports only the other provider's customer prefix and exports only its own. Customer endpoints use their local ISP router as the default gateway. The ISP routers have no default route in this first experiment.

## 5. Addressing rules

- Every router gets a stable loopback address.
- Point-to-point links use small dedicated subnets; use /31 for IPv4 and /127 for IPv6 where supported and appropriate.
- IXP peering LANs use dedicated shared subnets, separate from operator infrastructure.
- Residential subscribers receive private IPv4 behind NAT/CGNAT and IPv6 according to the ISP's policy.
- Enterprise customers can be multihomed and may receive provider-independent simulated prefixes.
- NAT and CGNAT pools must be explicit and must not overlap customer LANs or infrastructure.
- IPv6 ULA is not a substitute for the synthetic global-like prefix when testing Internet routing.
- All address allocations should eventually be generated from one canonical YAML inventory and checked for overlap in CI.

## 6. Future IPAM inventory

The planned machine-readable source will live under inventory/, with separate records for:
- autonomous systems and operator metadata;
- IPv4 and IPv6 prefix ownership;
- loopbacks and infrastructure subnets;
- point-to-point links;
- IXP peering LANs;
- residential and enterprise subscriber pools;
- DNS reverse zones.

Do not hand-allocate new ranges without updating the canonical inventory and checking for overlap.

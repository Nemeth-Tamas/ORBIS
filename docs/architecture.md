# ORBIS architecture

## 1. Design objective

Build a self-contained, reproducible miniature Internet on the main Windows PC. The lab uses real routing stacks and real packet forwarding while remaining isolated from the physical network and public Internet during experiments.

The architecture separates the Windows host, the Linux lab host, the management plane and the simulated data plane.

## 2. Virtualization layers

~~~text
Main Windows 11 PC
|
+-- Hyper-V
    |
    +-- Orbis VM
        |
        +-- Ubuntu Server 24.04.5 LTS
            |
            +-- Docker Engine
            |   |
            |   +-- Containerlab
            |       +-- FRRouting routers
            |       +-- Linux customer hosts and services
            |       +-- DNS, DHCP and application nodes
            |       +-- Linux bridges / veth links
            |
            +-- Optional QEMU/KVM appliances
                +-- MikroTik CHR, only if a later experiment needs it
~~~

Hyper-V is the outer hypervisor. Docker and Containerlab run inside the Ubuntu guest. WSL2 is not the primary runtime.

## 3. VM configuration

| Resource | Confirmed configuration |
|---|---|
| vCPU | 12 |
| RAM | Fixed 16 GiB; Hyper-V Dynamic Memory disabled |
| VHDX | 200 GB dynamically expanding |
| VHDX location | E:\Hyper-V\Orbis |
| Guest OS | Ubuntu Server 24.04.5 LTS |
| Hyper-V generation | 2 |
| Guest RAM observation | 15 GiB total and 14 GiB available in free -h |
| Docker memory observation | 16,766,554,112 bytes (approximately 15.62 GiB) |
| Docker | 29.10.2 |
| Containerlab | 0.83.0 |

AMD-V is exposed to the guest and kvm_amd/kvm modules are loaded. Actual QEMU/KVM acceleration has not been tested and is not required for FRR containers. Hyper-V Dynamic Memory is disabled, so a balloon-pressure experiment is not currently applicable.

## 4. Network planes

### 4.1 Provisioning WAN

- Hyper-V switch: Default Switch.
- Purpose: temporary Ubuntu package downloads and container image pulls.
- Not part of the simulated Internet.
- Disconnect this adapter before ordinary lab experiments.
- Never bridge it to the management or simulated data-plane networks.
- Never enable Windows ICS or Linux forwarding to make the lab reachable from the Internet.

### 4.2 Management plane

- Hyper-V switch: Orbis-MGMT, type Internal.
- Windows host address: 172.31.250.1/24.
- Ubuntu guest address: 172.31.250.2/24.
- No default gateway on the Ubuntu management interface.
- Used for SSH, deployment and controlled observability.
- Must not become a gateway between the physical network and the lab.

### 4.3 Containerlab management bridge

The first topology defines a separate Docker bridge:
- Name: orbis-firstnet-mgmt.
- IPv4 subnet: 172.31.251.0/24.
- IP masquerading disabled.
- Containerlab external-access disabled.
- No IPv6 management subnet in the initial lab.

The first successful deployment created this bridge and assigned:
- FiberLink customer: 172.31.251.2.
- NovaTel customer: 172.31.251.3.
- FiberLink router: 172.31.251.4.
- NovaTel router: 172.31.251.5.

This bridge is an out-of-band control path for the containers, not simulated Internet transit. The Docker network currently reports Internal=false and nat-unprotected gateway mode, although IP masquerading is disabled and Containerlab external access is disabled. ORBIS therefore adds a host forwarding policy in Docker's DOCKER-USER chain. The policy blocks routed traffic both from and into the management bridge for IPv4 and IPv6. The manually tested rules blocked the forced IPv4 host-egress attempt; the persistent implementation is committed but still needs to be installed and verified on the guest.

### 4.4 Simulated data plane

All simulated router/customer links are Containerlab-created veth pairs inside the Ubuntu VM. They are not attached to any physical or external Hyper-V switch.

The first topology is:

~~~text
Customer A                         Customer B
198.18.16.10                       198.18.32.10
2001:db8:101:1::10                 2001:db8:102:1::10
     |                                  |
NovaTel AS65101  ===== dual-stack ==== FiberLink AS65102
                   eBGP
~~~

The successful initial deployment created these links:
- customer-novatel:eth1 ↔ novatel:eth1.
- novatel:eth2 ↔ fiberlink:eth2.
- fiberlink:eth1 ↔ customer-fiberlink:eth1.

Each ISP advertises only its own customer prefix. Both ISP routers have no default route, and each customer uses its local ISP router as its default gateway. All four dual-stack eBGP sessions are Established, the remote customer prefixes are installed, and bidirectional IPv4/IPv6 customer pings and traceroutes have passed. Public IPv4/IPv6 egress tests through the ISP routers fail as expected.

### 4.5 Host forwarding policy

The host's IPv4 forwarding is enabled for Docker, so the global FORWARD default policy alone is not a sufficient boundary. Docker installs its own forwarding ACCEPT rules. ORBIS uses a dedicated ORBIS-ISOLATION chain, jumped to from the start of DOCKER-USER in both iptables and ip6tables.

For each protected management bridge:
- Drop forwarded packets arriving from that bridge and leaving through another interface.
- Drop forwarded packets arriving from another interface and entering that bridge.
- Return all unrelated forwarded traffic to Docker's normal processing.

The policy does not affect Layer-2 traffic between peers on the same bridge. It does not filter host-local INPUT/OUTPUT traffic or Windows/Hyper-V routing. See docs/security/host-isolation.md for implementation, tests and limitations.

### 4.6 Isolation acceptance checks

Before normal experiments:
- Provisioning-WAN is disconnected.
- Orbis-MGMT has no default gateway on the Ubuntu guest.
- IPv4 and IPv6 DOCKER-USER policies block forwarding both into and out of each ORBIS management bridge.
- Forced IPv4 host-gateway probes from simulated customers fail and increment the ORBIS DROP counter when the host has an upstream default route.
- No simulated router or customer network has a path to the physical LAN.
- IPv4 public-address connectivity from simulated nodes fails.
- IPv6 global-address connectivity from simulated nodes fails.
- Host-local services reachable from the Docker bridge are inventoried and explicitly reviewed.
- Windows Hyper-V routing, forwarding and Internet Connection Sharing are checked.
- Windows can still reach Ubuntu over Orbis-MGMT.
- Functional tests pass again with Provisioning-WAN disconnected.

Isolation must be tested, not inferred from the topology drawing or the absence of a default route in one node.

## 5. Network lab implementation

### Primary implementation

- Containerlab for topology lifecycle and link definitions.
- Containerlab's native FRR node kind for routing nodes.
- Lightweight Linux containers for endpoints, services and traffic generators.
- Linux bridges and veth pairs for virtual Ethernet.
- Linux traffic control/netem for delay, jitter, loss and rate shaping.
- Python and pytest for experiment orchestration and acceptance tests.

### Optional RouterOS integration

MikroTik CHR is secondary and is not a dependency for the initial build. Revisit nested KVM and QEMU only when a RouterOS-specific experiment is justified. Verify actual /dev/kvm acceleration before relying on VM-based appliances. Account for CHR licensing and throughput restrictions.

## 6. Logical Internet

The eventual topology will include:
- Two or more transit providers.
- Competing residential/business ISPs.
- An Internet exchange with a route server and bilateral peering.
- Hosting, DNS and content networks.
- Residential, mobile and enterprise customer networks.
- A virtual home network and virtual CELLNET network in a later phase.

Each operator receives a private-use ASN, address allocations and explicit routing policy. The exchange is a Layer 2 interconnection fabric; its route server distributes eligible routes but is not a transit forwarding hop.

## 7. Routing and service layers

| Function | Initial technology |
|---|---|
| Interior routing | OSPFv2 and OSPFv3 with FRR |
| Inter-AS routing | eBGP with FRR |
| Route policy | Prefix lists, route maps, communities, local preference and AS-path policy |
| IPv4 | Synthetic lab-only address space |
| IPv6 | Documentation prefix for simulated global-like addressing; ULA for internal-only services |
| NAT / CGNAT | nftables initially; RouterOS where useful |
| Recursive DNS | Unbound |
| Authoritative DNS | BIND 9 |
| DHCP | Kea |
| VPN | WireGuard, only for later virtual customer-network scenarios |
| Monitoring | Lightweight tools first; Prometheus/Grafana when justified |

DNS must be self-contained. Lab recursive resolvers will use the lab's own root hints and authoritative hierarchy, not the public DNS root system.

## 8. Reproducibility

- Store topology YAML, node configs, templates, inventories and experiment definitions in Git.
- Pin software versions and container images; record image digests.
- Keep secrets out of the repository.
- Prefer generated configurations from canonical YAML inventory.
- Provide scripts for deploy, status, test, experiment, reset and destroy.
- Ensure a clean deployment can reproduce the documented baseline.
- Record resource use and convergence results for experiments.

## 9. Growth strategy

Start with two ISPs, one eBGP peering link and one customer network behind each ISP. Prove IPv4/IPv6 route exchange and forwarding. Then add OSPF inside provider networks, redundant paths, upstream transit, an IXP, NAT/CGNAT, DNS, hosting, traffic impairment and fault injection. Add CHR and virtual home/CELLNET networks only when justified.

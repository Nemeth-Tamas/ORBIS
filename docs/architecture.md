# ORBIS architecture

## 1. Design objective

Build a self-contained, reproducible miniature Internet on the main Windows PC. The lab should contain real routing stacks and real packet forwarding while remaining isolated from the physical network and public Internet during experiments.

The architecture separates the Windows host, the Linux lab host, the management plane and the simulated data plane.

## 2. Virtualization layers

~~~text
Main Windows 11 PC
|
+-- Hyper-V
    |
    +-- Orbis VM
        |
        +-- Ubuntu Server 24.04 LTS
            |
            +-- Docker Engine
            |   |
            |   +-- Containerlab
            |       +-- FRRouting nodes
            |       +-- Linux hosts and services
            |       +-- DNS, DHCP and application nodes
            |       +-- Linux bridges / veth links
            |
            +-- Optional QEMU/KVM appliances
                +-- MikroTik CHR (after KVM validation)
~~~

Hyper-V is the outer hypervisor. Containerlab and Docker run inside the Ubuntu guest. WSL2 is not the primary runtime for this project.

## 3. Initial VM sizing

| Resource | Configuration |
|---|---|
| vCPU | 12 |
| RAM | Dynamic: 4 GB startup, 2 GB minimum, 16 GB maximum |
| Memory buffer | 20% |
| VHDX | 200 GB dynamically expanding |
| VHDX location | E:\Hyper-V\Orbis |
| Guest OS | Ubuntu Server 24.04 LTS |
| Hyper-V generation | 2 |
| Nested virtualization | Enabled at Hyper-V processor level; guest KVM must be tested |

The memory settings are targets until verified with Hyper-V and from inside Ubuntu. Container memory requirements will be measured rather than assumed. The HDD-backed VHDX is acceptable for initial routing experiments; packet captures, image extraction and VM I/O may be slower.

## 4. Network planes

### 4.1 Provisioning WAN

- Hyper-V switch: Default Switch.
- Purpose: temporary Ubuntu package downloads and container image pulls.
- Not part of the simulated Internet.
- Disconnect this adapter before ordinary lab experiments.
- Do not bridge it to the management or simulated data-plane networks.
- Do not enable Windows ICS or Linux forwarding to make the lab reachable from the Internet.

### 4.2 Management plane

- Hyper-V switch: Orbis-MGMT, type Internal.
- Windows host address: 172.31.250.1/24.
- Ubuntu guest address: 172.31.250.2/24, planned.
- No default gateway on this interface.
- Used for SSH, deployment, configuration and controlled observability.
- Must not act as a gateway between the host's physical network and the lab.

### 4.3 Simulated data plane

Containerlab will create the simulated provider, exchange, customer and service networks inside the Ubuntu guest. These networks must not be attached to a physical or external Hyper-V switch.

The data plane must not gain external connectivity through Docker NAT, a Linux default route, IP forwarding, Windows routing, ICS or an accidental bridge. The exact Containerlab management-network design will be reviewed and tested before declaring isolation complete.

### 4.4 Isolation acceptance checks

Before normal experiments:

- Provisioning-WAN is disconnected.
- The Orbis management interface has no default route.
- No forwarding exists between the management and provisioning interfaces.
- No simulated router or customer network has a path to the physical LAN.
- IPv4 public-address connectivity from simulated nodes fails.
- IPv6 global-address connectivity from simulated nodes fails.
- DNS tests use the lab's own DNS hierarchy and do not silently fall back to public resolvers.
- Windows can still reach the Ubuntu management address over Orbis-MGMT.

Isolation must be tested, not inferred from the topology drawing.

## 5. Network lab implementation

### Primary implementation

- Containerlab for topology lifecycle and link definitions.
- FRRouting for routers and routing protocols.
- Lightweight Linux containers for endpoints, services and traffic generators.
- Linux bridges and veth pairs for virtual Ethernet.
- Linux traffic control/netem for delay, jitter, loss and rate shaping.
- Python and pytest for experiment orchestration and acceptance tests.

### Optional RouterOS integration

MikroTik CHR is a secondary implementation used to test interoperability with RouterOS. It is not a dependency for the initial FRR milestones.

CHR integration depends on working nested virtualization and the selected Containerlab/QEMU integration method. Verify /dev/kvm and a small QEMU test before committing to this design. Account for CHR license and throughput restrictions when planning performance tests.

## 6. Logical Internet

The eventual topology will include:

- Two or more transit providers.
- Competing residential/business ISPs.
- An Internet exchange with a route server and optional bilateral peering.
- Hosting, DNS and content networks.
- Residential, mobile and enterprise customer networks.
- A virtual home network and a virtual CELLNET network in a later phase.

Each operator receives a private-use ASN, address allocations and explicit routing policy. The exchange is a Layer 2 interconnection fabric; its route server distributes eligible routes but is not a transit forwarding hop.

## 7. Routing and service layers

| Function | Initial technology |
|---|---|
| Interior routing | OSPFv2 and OSPFv3 with FRR |
| Inter-AS routing | eBGP with FRR |
| Route policy | Prefix lists, route maps, communities, local preference and AS-path policy |
| IPv4 | Synthetic lab-only address space |
| IPv6 | Documentation prefix for simulated global addressing; ULA for internal-only services |
| NAT / CGNAT | nftables initially; RouterOS where useful |
| Recursive DNS | Unbound |
| Authoritative DNS | BIND 9 |
| DHCP | Kea |
| VPN | WireGuard, only for later virtual customer-network scenarios |
| Monitoring | Lightweight tools first; Prometheus/Grafana when justified |

DNS must be self-contained. Lab recursive resolvers will use the lab's own root hints and authoritative hierarchy, not the public DNS root system.

## 8. Reproducibility

- Store topology YAML, node configs, templates, inventories and experiment definitions in Git.
- Pin software versions and container images.
- Keep secrets out of the repository.
- Prefer generated configurations from canonical YAML inventory.
- Provide make targets or scripts for deploy, status, test, experiment, reset and destroy.
- Ensure a clean deployment can reproduce the documented baseline.
- Record resource use and convergence results for experiments.

## 9. Growth strategy

Start with two FRR routers and two Linux endpoints. Add one capability at a time: IPv4/IPv6 forwarding, OSPF, eBGP, transit policy, IXP peering, customer access, NAT/CGNAT, DNS, traffic impairment, fault injection, then CHR and the virtual home/CELLNET networks.

Do not deploy the full target topology in the first milestone.

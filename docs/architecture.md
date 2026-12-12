# ORBIS architecture

## 1. Objective

Build a realistic, isolated miniature Internet on the main Windows PC. Use real network operating systems and real packet forwarding so that routing, policy, failure and service behaviour can be explored across vendors.

ORBIS is a personal learning lab, not a production ISP. The design should be reproducible and reasonably isolated without turning every milestone into a production security audit.

## 2. Platform direction

GNS3 is now the primary interactive topology environment. The earlier Containerlab build remains a tested reference and a useful automation path.

~~~text
Main Windows 11 PC
|
+-- GNS3 GUI
|   |
|   +-- ORBIS GNS3 project
|       |
|       +-- GNS3 controller / compute server
|           (exact backend and location to be confirmed)
|           |
|           +-- Dynamips: Cisco 7200
|           +-- QEMU: Cisco CSR1000v
|           +-- QEMU: MikroTik CHR
|           +-- Docker: FRRouting
|
+-- Hyper-V
    |
    +-- Orbis Ubuntu Server 24.04.5 VM
        |
        +-- Docker Engine
        +-- Containerlab 0.83.0
        +-- completed two-AS FRR proof of concept
        +-- existing host-forwarding isolation service
~~~

The GNS3 GUI, controller, compute server and emulators are separate roles. The current devices are booted and usable, but the exact GNS3 compute backend (GNS3 VM, Windows local server or another remote server) has not yet been recorded. Do not assume that the existing Orbis Ubuntu VM is hosting GNS3.

GNS3's documentation recommends using the GNS3 VM on Windows when running QEMU appliances or more complex topologies. Confirm the active backend before changing it or moving appliances. References:
- https://docs.gns3.com/docs
- https://docs.gns3.com/docs/using-gns3/design/architecture
- https://docs.gns3.com/docs/getting-started/installation/remote-server

## 3. Existing Windows / Hyper-V foundation

The project runs on the main Windows PC, not Nimbus.

| Item | Confirmed state |
|---|---|
| Physical host | Main Windows 11 PC |
| CPU | AMD Ryzen 9 7900X |
| Outer hypervisor | Hyper-V |
| Existing VM | Orbis, Generation 2 |
| VM vCPU | 12 |
| VM memory | Fixed 16 GiB; Dynamic Memory disabled |
| VM disk | 200 GB dynamically expanding VHDX on E:\Hyper-V\Orbis |
| Guest OS | Ubuntu Server 24.04.5 LTS |
| Docker Engine | 29.10.2 |
| Containerlab | 0.83.0 |

The Orbis VM is the original Containerlab host. It remains available, but its future role relative to GNS3 is undecided. Do not install a second GNS3 server or repurpose the VM until the actual current GNS3 backend has been identified.

## 4. Current GNS3 device bench

All four devices have booted and their consoles are accessible. They are not yet connected to each other, and no ORBIS addressing or routing configuration has been applied.

| Temporary test role | Proposed ASN | Appliance | Engine | Observed image/software |
|---|---:|---|---|---|
| Titan Transit | 65001 | Cisco 7200 | Dynamips | IOS 12.4(24)T5 |
| FiberLink | 65102 | Cisco CSR1000v | QEMU | csr1000v-universalk9.17.03.06-serial.qcow2; boot log reported IOS-XE 17.3.05 |
| NovaTel | 65101 | MikroTik CHR | QEMU | RouterOS 7.24.5 |
| AtlasNet | 65002 | FRRouting | Docker | FRR 10.3 |

The labels and ASNs are a proposed first interoperability-test mapping, not yet configured. The CSR image filename and boot-time version string differ; record the actual running version during the first CLI inventory.

### Cisco 7200 interfaces

The original template exposed one FastEthernet interface. A PA-2FE-TX adapter was added in slot 1. The console showed:
- FastEthernet0/0
- FastEthernet1/0
- FastEthernet1/1

They were administratively down at initial boot, as expected before configuration or link activation.

### QEMU selection

The standard 64-bit executable /usr/bin/qemu-system-x86_64 version 10.2.1 was selected for the CSR template. This records the selection made in the appliance configuration; it does not by itself prove which host is running QEMU or that nested acceleration is enabled.

## 5. First multi-vendor topology

The proposed first test is a simple chain with one AS per vendor:

~~~text
Titan Transit       FiberLink          NovaTel            AtlasNet
Cisco 7200  -------- CSR1000v ---------- MikroTik CHR ----- FRRouting
AS65001              AS65102             AS65101            AS65002
~~~

This is an interoperability test, not yet the final Internet topology. The immediate sequence is:

1. Confirm the GNS3 compute server and project location.
2. Save the GNS3 project.
3. Inspect and record actual interface names on all four devices.
4. Connect the three point-to-point links in the GNS3 canvas.
5. Allocate non-overlapping IPv4 /31 and IPv6 /127 link prefixes.
6. Configure one link and one eBGP session at a time.
7. Verify route exchange and end-to-end forwarding.
8. Add customer endpoints and realistic routing policy after the four-router baseline works.

Do not assume interface names from an appliance template. Read them from the running devices before assigning links or addresses.

## 6. Network planes and isolation

### 6.1 Physical and management access

The existing Orbis VM has two Hyper-V adapters:

- **Provisioning-WAN:** Hyper-V Default Switch, used temporarily for Ubuntu package and container image downloads.
- **Management:** Internal switch Orbis-MGMT; Windows host 172.31.250.1/24, Ubuntu guest 172.31.250.2/24, with no default gateway on the guest management interface.

These adapters belong to the existing Ubuntu VM. They are not simulated ISP links.

### 6.2 GNS3 data plane

GNS3 router links should remain inside the emulated lab. Do not attach simulated ISP/customer links to a physical/external Hyper-V switch or a Windows Cloud/NAT connection that gives the lab unintended access to the real LAN or Internet.

The lab should use synthetic addresses and test traffic. Do not connect real home or CELLNET networks without a separately scoped design and explicit decision.

### 6.3 Existing Containerlab management plane

The earlier Containerlab topology uses Docker management bridge orbis-firstnet-mgmt on 172.31.251.0/24, with masquerading disabled and Containerlab external access disabled. A persistent IPv4/IPv6 forwarding policy is installed in Docker's DOCKER-USER chain. The functional customer tests and practical host-gateway bypass test passed, and policy reapplication after Docker restart was verified.

That isolation work applies to the existing Orbis/Containerlab environment. It does not automatically prove anything about the GNS3 compute backend or Windows host networking. Keep GNS3 links separate from physical networks and perform only the practical checks needed for the GNS3 milestone.

## 7. Logical Internet design

The planned ecosystem uses the existing allocations in docs/addressing-plan.md.

| ASN | Operator | Intended role |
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

The IXP switching fabric is Layer 2. Its route server distributes eligible routes but is not a transit forwarding hop.

The first GNS3 test uses Titan, FiberLink, NovaTel and AtlasNet as temporary roles for the four available devices. Final transit/peering relationships and policies will be designed after basic interoperability works.

## 8. Routing and services

| Function | Intended technology |
|---|---|
| Inter-AS routing | eBGP across Cisco IOS, IOS-XE, RouterOS and FRRouting |
| Interior routing | OSPFv2/OSPFv3; IS-IS where useful |
| Route policy | Prefix filters, route maps, communities, local preference, MED and AS-path policy |
| IPv4 | Synthetic lab-only address space from docs/addressing-plan.md |
| IPv6 | Documentation prefix for simulated global-like addressing; ULA for internal-only services |
| NAT / CGNAT | RouterOS and/or Linux nftables |
| Recursive DNS | Unbound |
| Authoritative DNS | BIND 9 |
| DHCP | Kea |
| Traffic impairment | GNS3 link settings and/or Linux tc netem, selected per experiment |
| Monitoring | Lightweight tools first; add larger stacks only when useful |

DNS must be self-contained. Lab resolvers will use the lab's own test root/delegation hierarchy rather than depending on public DNS infrastructure.

## 9. Reproducibility and image handling

- Keep GNS3 project metadata, sanitized device configs, inventories and experiment notes in Git after their paths are confirmed.
- Keep proprietary router images and virtual disks outside Git. Do not commit Cisco IOS/IOS-XE binaries or CHR disk images.
- Never commit passwords, tokens, private keys or real customer data.
- Record appliance template names, software versions, interface maps and compute placement.
- Pin container image versions where practical.
- Preserve the existing Containerlab topology and scripts as a separate reproducible implementation.
- Record actual test output and limitations; do not describe an untested design as working.

## 10. Growth strategy

Start with the four-router multi-vendor chain and prove dual-stack eBGP. Then add OSPF inside providers, transit redundancy and policy, an IXP, customer access, NAT/CGNAT, DNS, hosting, traffic impairment and fault injection. Add virtual home and CELLNET networks only after the isolated simulated Internet is stable.

Keep each step small and manually understandable. The goal is to learn networking, not to build a production control plane or a large automation framework before the first packets flow.

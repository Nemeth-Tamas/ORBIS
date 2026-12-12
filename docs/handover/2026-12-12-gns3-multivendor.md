# ORBIS handover — GNS3 multi-vendor lab

**Date:** 2026-12-12  
**Repository:** https://github.com/Nemeth-Tamas/ORBIS  
**Branch:** master  
**Current milestone:** M2 — GNS3 multi-vendor foundation

## What ORBIS is

A miniature simulated Internet running on the user's main Windows PC, not Nimbus. It is a personal networking learning lab, not a production ISP. The goal is to build competing autonomous systems, transit providers, an IXP, IPv4/IPv6 routing, DNS, residential/enterprise networks, NAT/CGNAT, link impairment and failover.

The project started with Ubuntu/Containerlab and has now moved its primary interactive experience to GNS3. The Containerlab implementation is preserved and passed; do not delete or redo it.

## Current host foundation

- Main PC: Windows 11, AMD Ryzen 9 7900X.
- Outer hypervisor: Hyper-V.
- Existing VM: Orbis, Ubuntu Server 24.04.5 LTS, Generation 2.
- Existing VM resources: 12 vCPU, fixed 16 GiB RAM, dynamically expanding 200 GB VHDX on E:\Hyper-V\Orbis.
- Existing Orbis VM has Docker Engine 29.10.2 and Containerlab 0.83.0.
- The Orbis VM hosts the old Containerlab proof of concept. Its role relative to GNS3 is not yet decided.
- GNS3 GUI is installed and being used on Windows.
- **Important unknown:** identify whether the current GNS3 nodes run on the GNS3 VM, the Windows local server or another remote compute server. Do not install/migrate compute components before identifying the current arrangement.

GNS3's official documentation recommends the GNS3 VM on Windows when using QEMU appliances and more complex topologies:
- https://docs.gns3.com/docs
- https://docs.gns3.com/docs/using-gns3/design/architecture

## Current four-device bench

The user confirmed all four devices boot and work. Console access is available. No inter-router links, ORBIS addressing or routing configuration has been applied yet.

| Temporary role | Proposed ASN | Appliance | Engine | Version/image | State |
|---|---:|---|---|---|---|
| Titan Transit | 65001 | Cisco 7200 | Dynamips | IOS 12.4(24)T5 | Booted, console works |
| FiberLink | 65102 | Cisco CSR1000v | QEMU | csr1000v-universalk9.17.03.06-serial.qcow2 | Booted, console works |
| NovaTel | 65101 | MikroTik CHR | QEMU | RouterOS 7.24.5 | Booted, console works |
| AtlasNet | 65002 | FRRouting | Docker | FRR 10.3 | Booted, console works |

These names/ASNs are a temporary test mapping based on the existing docs/addressing-plan.md. They are not yet configured on the routers.

### Details worth retaining

**Cisco 7200**
- IOS banner: 12.4(24)T5, C7200-ADVENTERPRISEK9-M.
- The default template initially had one FastEthernet port.
- A PA-2FE-TX adapter was added in slot 1.
- Visible interfaces: FastEthernet0/0, FastEthernet1/0, FastEthernet1/1.
- Initial interface state was administratively down; no configuration yet.

**Cisco CSR1000v**
- Selected Cisco Software Download item: serial, non-EFI QCOW2 file csr1000v-universalk9.17.03.06-serial.qcow2.
- QEMU executable selected in the template: /usr/bin/qemu-system-x86_64 version 10.2.1.
- Boot output reported IOSXE version 17.3.05 detected, despite the filename containing 17.03.06. Check the actual version with a show command once starting configuration.
- Initial autoinstall appeared during first boot; the user subsequently confirmed the device was working.

**MikroTik CHR**
- RouterOS 7.24.5.
- Initial admin login/password setup was encountered; user confirmed the router is working.
- Never record the password in Git or chat handover.

**FRRouting**
- GNS3 Docker appliance.
- FRR 10.3.
- Startup output reported all daemons up and showed the FRRDocker-1# prompt.

## First proposed topology

A simple linear chain provides three eBGP adjacencies across four network operating systems:

~~~text
Titan Transit       FiberLink          NovaTel            AtlasNet
Cisco 7200  -------- CSR1000v ---------- MikroTik CHR ----- FRRouting
AS65001              AS65102             AS65101            AS65002
~~~

This is only the first interoperability exercise. Final transit/peering relationships will be designed later.

## Exact working style required

The user wants to learn by doing and manually type all commands.

- Give one small step at a time.
- State exactly where the action/command belongs (GNS3 GUI, Cisco console, RouterOS terminal, FRR vtysh, Windows PowerShell or VS Code Remote SSH).
- Explain briefly what the command does.
- Wait for the user to run it and share the output before proceeding.
- Do not provide a giant configuration paste or a long list of commands.
- Do not execute commands on the user's behalf.
- The user manually creates and connects nodes on the GNS3 canvas and types all router configuration.
- When repository files need changes, show the exact path and full contents/precise patch for the user to enter in VS Code, unless the user explicitly asks for direct GitHub-side changes.
- Avoid excessive diagnostics, micro-fixes and production-grade security rabbit holes.

## Next chat: start with this one task

**Identify the current GNS3 compute backend.**

Do not start by configuring BGP or installing more software. First establish where the already-running QEMU and Docker nodes are executing and record:
- GNS3 version.
- Whether the GNS3 VM is installed/running.
- Which server the four nodes are assigned to.
- GNS3 project name and save path.

Then save a baseline project and inspect interface names, one device at a time. Do not assume the project name or file path; ask the user to show the relevant GNS3 screen if needed.

After that, proceed in this order:
1. Record interface names on each router.
2. Connect the three point-to-point links in GNS3.
3. Allocate non-overlapping IPv4 /31 and IPv6 /127 prefixes.
4. Configure one link at a time.
5. Establish the three eBGP adjacencies, one at a time.
6. Verify route propagation and end-to-end forwarding.
7. Add customer endpoints and more realistic ISP policies.

## Previous work that must be preserved

M0 practical host foundation/isolation passed. M1 Containerlab dual-stack eBGP between NovaTel AS65101 and FiberLink AS65102 passed. The existing repository contains:
- topology/first-network.clab.yml
- configs/first-network/
- scripts/ for deploy, test, destroy and host isolation
- systemd/orbis-host-isolation.service
- docs/experiments/001-two-as-ebgp.md

Do not delete or overwrite that work as part of the GNS3 transition.

## Image and secret handling

- Cisco IOS/IOS-XE and CHR images stay on the user's local GNS3 compute storage.
- Never commit appliance disk images, licensed software binaries, passwords, private keys, tokens or customer data.
- Keep sanitized configuration and project metadata in Git when their location is known.

## Immediate milestone definition

M2 is complete when:
- The GNS3 compute arrangement and project path are documented.
- All four devices can be reopened from the saved project.
- Three inter-router links are connected.
- Three eBGP sessions establish across the four different platforms.
- IPv4 and IPv6 test prefixes propagate as intended.
- A simple link-down test demonstrates route withdrawal or alternate-path behaviour.

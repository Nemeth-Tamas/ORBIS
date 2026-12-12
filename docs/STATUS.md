# ORBIS project status

Last updated: 2026-12-12

## Current milestone

**M0 — Host foundation and practical isolation: Passed.**  
**M1 — Containerlab dual-stack proof of concept: Passed.**  
**M2 — GNS3 multi-vendor foundation: In progress.**

The project has changed its primary interactive platform from a Containerlab-first workflow to GNS3. The existing Containerlab implementation is retained and its results remain valid.

**Current GNS3 result:** one Cisco 7200, one Cisco CSR1000v, one MikroTik CHR and one FRRouting node have all booted successfully and have working consoles. They are not yet connected to each other; no ORBIS IP addressing, routing or BGP configuration has been applied.

## Host and virtualization

| Item | Confirmed state |
|---|---|
| Physical host | Main Windows 11 PC; not Nimbus |
| CPU | AMD Ryzen 9 7900X |
| Outer hypervisor | Hyper-V |
| Existing Linux VM | Orbis, Generation 2 |
| VM CPU | 12 vCPU |
| VM memory | Fixed 16 GiB; Hyper-V Dynamic Memory disabled |
| VM disk | 200 GB dynamically expanding VHDX on E:\Hyper-V\Orbis |
| Guest OS | Ubuntu Server 24.04.5 LTS |
| Docker Engine | 29.10.2 |
| Containerlab | 0.83.0 |

The Orbis Ubuntu VM was built for the original Containerlab implementation and remains operational. Its future relationship to the GNS3 compute environment is undecided. **Do not assume it is currently hosting GNS3.**

## GNS3 environment

| Item | Current state |
|---|---|
| GNS3 GUI | Installed and being used on Windows |
| GNS3 project name/path | Not yet recorded |
| GNS3 version | Not yet recorded |
| GNS3 controller/compute location | Not yet confirmed (GNS3 VM vs Windows local vs remote server) |
| QEMU executable selected for CSR template | /usr/bin/qemu-system-x86_64, version 10.2.1 |
| QEMU acceleration | Not independently verified |
| Inter-router links | Not created/verified yet |
| ORBIS device addressing | Not configured |
| BGP/OSPF | Not configured on the GNS3 devices |

GNS3 separates the GUI, controller, compute and emulators. Its documentation recommends the GNS3 VM on Windows when using QEMU appliances and more complex topologies. The next session must identify the active compute backend before changing any server or VM configuration.

References:
- https://docs.gns3.com/docs
- https://docs.gns3.com/docs/using-gns3/design/architecture

## Four-device GNS3 bench

All four devices booted and console access was confirmed by the user on 2026-12-12.

| Temporary role | Proposed ASN | Device / engine | Observed version or image | State |
|---|---:|---|---|---|
| Titan Transit | 65001 | Cisco 7200 / Dynamips | IOS 12.4(24)T5 | Booted; console works |
| FiberLink | 65102 | Cisco CSR1000v / QEMU | Selected csr1000v-universalk9.17.03.06-serial.qcow2; boot log reported IOS-XE 17.3.05 | Booted; console works |
| NovaTel | 65101 | MikroTik CHR / QEMU | RouterOS 7.24.5 | Booted; console works |
| AtlasNet | 65002 | FRRouting / Docker | FRR 10.3; daemons reported up | Booted; console works |

The role names and ASNs are proposed for the first interoperability test; they have not yet been configured on the devices.

### Device notes

**Cisco 7200**
- Console reported Cisco IOS 12.4(24)T5, C7200-ADVENTERPRISEK9-M.
- A PA-2FE-TX adapter was added in slot 1 after the initial template exposed only one Ethernet interface.
- Console showed FastEthernet0/0, FastEthernet1/0 and FastEthernet1/1.
- Interfaces were administratively down at initial boot; no addressing is configured.

**Cisco CSR1000v**
- Selected image: csr1000v-universalk9.17.03.06-serial.qcow2 (serial, non-EFI QCOW2 variant).
- Selected QEMU executable: /usr/bin/qemu-system-x86_64 v10.2.1.
- Boot console reported “IOSXE version 17.3.05 detected”, despite the selected filename saying 17.03.06. Verify the actual running version during the first CLI inventory.
- Initial autoinstall was encountered during first boot; the device subsequently booted and the user confirmed it is working.

**MikroTik CHR**
- RouterOS 7.24.5.
- Console reached the RouterOS prompt after initial login/password setup.
- Do not record or commit the password.

**FRRouting**
- GNS3 Docker appliance.
- FRR 10.3.
- Startup output reported routing daemons up and the FRRDocker-1# prompt available.

## First proposed GNS3 topology

A simple four-AS chain is proposed for cross-vendor eBGP:

~~~text
Titan Transit       FiberLink          NovaTel            AtlasNet
Cisco 7200  -------- CSR1000v ---------- MikroTik CHR ----- FRRouting
AS65001              AS65102             AS65101            AS65002
~~~

This is a test topology, not a final Internet design. Do not allocate addresses or configure interfaces until the actual interface names and link endpoints have been inspected.

## Next actions — start here in the next chat

1. **Identify the GNS3 compute backend** used by the four running nodes (GNS3 VM, Windows local server or remote server). Record its location and version. Do not install or migrate anything yet.
2. Record the actual GNS3 project name and save location; save a baseline project.
3. Inspect each router's interface list and record the interface mapping for the three intended links.
4. Connect the four routers in the GNS3 canvas, one link at a time.
5. Allocate three non-overlapping IPv4 /31 and IPv6 /127 point-to-point networks using the existing plan as the reference.
6. Configure and test one eBGP adjacency at a time. The user types every command manually.

**Interaction requirement:** provide one small step at a time, state exactly which console or terminal it belongs in, explain the command briefly, then wait for the user to run it and share the output. Do not provide a large paste-all configuration or execute commands on the user's behalf.

## Existing Containerlab implementation — retained and passed

The original Containerlab topology remains in topology/first-network.clab.yml with supporting FRR configs and scripts. It deployed:
- NovaTel AS65101.
- FiberLink AS65102.
- One synthetic customer behind each ISP.

Verified results:
- All four IPv4/IPv6 eBGP sessions Established.
- Each ISP installed the remote customer's IPv4 and IPv6 prefix.
- Bidirectional customer IPv4 and IPv6 pings passed.
- IPv4 and IPv6 traceroutes showed the expected two-AS path.
- Neither ISP had a default route.
- Customers could not reach the public IPv4/IPv6 test addresses through the simulated ISPs.
- The persistent IPv4/IPv6 Docker forwarding isolation policy blocked the tested host-gateway bypass from both customers.
- The isolation service reapplied its policy after Docker restart; both IPv4 and IPv6 DOCKER-USER jump checks succeeded.

This was practical isolation for a personal learning lab, not a production security audit. Do not reopen the exhaustive host-hardening checklist unless the network design changes or real networks are deliberately attached.

See docs/experiments/001-two-as-ebgp.md and docs/security/host-isolation.md.

## Repository and source of truth

Repository: https://github.com/Nemeth-Tamas/ORBIS  
Default branch: master

The repository currently contains the Containerlab implementation and the GNS3 architecture/handover documentation. GNS3 project metadata and sanitized device configurations should be added once their actual paths are confirmed.

Never commit Cisco IOS/IOS-XE binaries, CHR disks, other proprietary appliance images, passwords, private keys, real customer data or sensitive packet captures.

## Known unknowns

- Exact GNS3 version.
- GNS3 compute backend and where it runs.
- GNS3 project name and filesystem location.
- Actual interface names on CSR1000v, CHR and FRR.
- Actual CSR1000v running software version (image filename and boot banner differ).
- Per-node CPU/RAM allocation and current host resource use.
- Whether the GNS3 project is already saved and can be reopened.

These are the only relevant setup facts to establish before wiring and configuring the first topology. Do not expand this list into unrelated infrastructure checks.

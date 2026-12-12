# ORBIS host isolation

**Status: practical host-forwarding isolation passed for the personal lab.**

## Purpose

Keep the Containerlab management bridge from becoming a forwarding path between simulated nodes, the Ubuntu host's other interfaces, the Hyper-V provisioning network, or the physical network.

The first lab's Docker management network is:

- Docker network: **orbis-firstnet-mgmt**
- IPv4 subnet: **172.31.251.0/24**
- Host bridge address: **172.31.251.1/24**
- Containerlab external access: disabled
- IP masquerading: disabled

The Hyper-V guest management interface is separate:

- Windows host: **172.31.250.1/24**
- Ubuntu guest: **172.31.250.2/24**
- Hyper-V switch: internal **Orbis-MGMT**

The provisioning adapter **eth0** is attached to Hyper-V Default Switch and is temporary.

## Threat boundary

The policy implemented here protects the **host's routed forwarding path** across the Docker management bridge. It does not claim that every possible host or Windows access path has been secured.

The following are distinct paths and must not be conflated:

1. **Container-to-container on the same Docker bridge:** Layer-2 switching; not routed through DOCKER-USER.
2. **Container-to-host service:** host-local INPUT path; not routed through DOCKER-USER.
3. **Host-to-container:** host-local OUTPUT path and return traffic.
4. **Container-to-another-host interface:** routed FORWARD path; filtered by this policy.
5. **Windows/Hyper-V routing or bridging:** outside the Ubuntu guest's Docker firewall; requires separate Windows-side verification.

The current host INPUT and OUTPUT policies were observed as ACCEPT. This policy does not change them. Container access to host-local services therefore remains a separate audit item.

## Firewall implementation

Docker creates and manages the DOCKER-USER chain. ORBIS installs a dedicated chain named ORBIS-ISOLATION and jumps to it at the beginning of DOCKER-USER.

For each configured ORBIS management bridge, both IPv4 and IPv6 policies deny:

- Packets entering from the management bridge and being forwarded out another interface.
- Packets entering from another interface and being forwarded into the management bridge.

Packets that do not cross a protected bridge return to Docker's normal processing. Traffic switched between peers on the same bridge is not affected.

The script first installs temporary direct DROP guards, builds the managed chain, activates the chain, and only then removes the temporary guards. This avoids opening a forwarding gap while converting the manually tested rules.

### Scripts

- **scripts/apply-host-isolation.sh:** idempotently applies the IPv4 and IPv6 policy.
- **scripts/install-host-isolation.sh:** installs and enables the systemd service.
- **systemd/orbis-host-isolation.service:** reapplies the policy after Docker starts/restarts.
- **scripts/deploy-first-network.sh:** reapplies the policy after Containerlab creates the management bridge.
- **scripts/test-first-network.sh:** verifies the policy and tests a forced IPv4 host-egress path.

The default protected network is **orbis-firstnet-mgmt**. Additional Docker bridge network names can be supplied as a comma-separated ORBIS_MANAGEMENT_NETWORKS environment variable.

## Install on Orbis

From the repository root:

~~~bash
bash scripts/install-host-isolation.sh
~~~

This installs a symlink to the repository script at **/usr/local/sbin/orbis-apply-host-isolation**, installs the systemd unit, enables it, and starts it.

If the Docker network does not exist at boot, the service logs a safe no-op. The deployment script applies the rules again after creating the topology.

To apply manually when the topology already exists:

~~~bash
bash scripts/apply-host-isolation.sh --required
~~~

To inspect:

~~~bash
sudo iptables -vnL DOCKER-USER
sudo ip6tables -vnL DOCKER-USER
sudo iptables -vnL ORBIS-ISOLATION
sudo ip6tables -vnL ORBIS-ISOLATION
systemctl status orbis-host-isolation.service
~~~

## Automated acceptance

Run:

~~~bash
bash scripts/test-first-network.sh
~~~

The host-isolation section verifies that:

- The Docker management bridge exists and is identified dynamically.
- The ORBIS chain is reached from both IPv4 and IPv6 DOCKER-USER chains.
- Both ingress and egress DROP rules exist for both address families.
- Each customer is temporarily given a more-specific route for **1.1.1.1/32** through the Docker bridge gateway.
- The forced probes fail; when the Ubuntu host has an IPv4 default route, the IPv4 DROP counter must increase.

The test removes the temporary customer routes after each probe.

## Evidence already collected

On 2026-12-12:

- Ubuntu net.ipv4.ip_forward=1; net.ipv6.conf.all.forwarding=0.
- IPv4 FORWARD default policy was DROP, but Docker's own DOCKER-FORWARD chain accepted traffic originating on the management bridge.
- IPv4 and IPv6 DOCKER-USER were initially empty.
- The management bridge had no IP masquerading rule, but the Docker network was Internal=false and used nat-unprotected gateway mode.
- The initial manual IPv4/IPv6 DROP rules blocked a forced IPv4 route from the NovaTel customer via 172.31.251.1 to 1.1.1.1; the IPv4 DROP counter increased by 3 packets / 252 bytes.
- The persistent policy was installed on Orbis using scripts/install-host-isolation.sh. The systemd service is enabled.
- The supplied systemd log shows the service starting and successfully installing IPv4 and IPv6 ORBIS forwarding rules for br-c6016bb43263.
- The expanded scripts/test-first-network.sh run passed the complete dual-stack BGP/customer suite.
- The host-isolation test verified IPv4 and IPv6 DOCKER-USER jumps and both DROP directions, confirmed systemd enablement, and forced both customer containers to route 1.1.1.1/32 via 172.31.251.1. Both probes failed and the IPv4 DROP counter increased from 0 to 2 packets. Temporary routes were removed.

The tested IPv4 forwarding path was blocked while Provisioning-WAN was attached, and the persistent policy was installed and active during the acceptance run.

After `sudo systemctl restart docker`, the journal showed orbis-host-isolation.service stopping and starting again. It rediscovered the management bridge and logged successful IPv4/IPv6 policy installation. Both IPv4 and IPv6 DOCKER-USER jump checks returned success. Docker-restart persistence is therefore verified.

## Scope for this personal lab

The core objective is to prevent accidental Internet transit from the simulated customer networks. That objective is covered by the ISP no-default-route design, customer public-egress tests, the host-forwarding DROP policy, forced IPv4 host-gateway probes, and the Docker-restart persistence check.

ORBIS is a personal learning lab, not a production network or a security appliance. The following are documented limitations, not blocking M0 tasks:

- Host-local INPUT services are not separately restricted by this policy.
- Windows/Hyper-V is not undergoing an exhaustive firewall or switch-ACL audit.
- IPv6 forwarding is disabled in Ubuntu; the IPv6 policy is installed, but no forced IPv6 forwarding test was performed.
- No separate guest-reboot or disconnected-WAN acceptance run is planned for the current scope.

If real home/CELLNET networks are attached to ORBIS, revisit the threat model and these boundaries before doing so.

## Important limitations

- The Docker network remains Internal=false; the current topology also specifies no masquerading and no Containerlab external access. The host firewall policy is an additional forwarding boundary, not a substitute for checking Docker's network configuration.
- The policy does not block same-bridge Layer-2 communication.
- The policy does not block containers from connecting to host-local services; host INPUT is a separate control.
- The policy does not configure Windows Firewall or Hyper-V switch ACLs.
- IPv6 forwarding is currently disabled in the Ubuntu guest. IPv6 rules are installed as defence in depth, but an IPv6 forced-forwarding counter test has not yet been performed.
- Do not attach real home or CELLNET networks to ORBIS until the separate Windows and guest isolation review is complete.

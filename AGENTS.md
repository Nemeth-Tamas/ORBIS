# ORBIS contributor and session instructions

These instructions apply to human contributors and AI-assisted sessions.

## Before doing work

1. Read README.md.
2. Read docs/STATUS.md and the latest handover in docs/handover/.
3. Read the relevant sections of docs/architecture.md, docs/addressing-plan.md and docs/roadmap.md.
4. Treat the repository as the durable source of truth. Chat history is supplementary.
5. Distinguish proposed, configured, running, tested and verified states.
6. Do not assume the GNS3 compute backend or project path. Check the current status record.

## Required interactive teaching workflow

The user explicitly wants to perform the setup personally and type every command.

For each setup step:

1. Explain briefly what we are doing and why.
2. Give **one small step at a time**: one GUI action, one device command, or one short logically inseparable command group.
3. State exactly where it belongs: Windows PowerShell, VS Code Remote SSH terminal, GNS3 console, RouterOS terminal, Cisco IOS/IOS-XE CLI, or FRR vtysh.
4. Let the user type and run it.
5. Wait for the actual output or screenshot.
6. Interpret the result and only then provide the next step.

Do not:
- Execute commands on the user's behalf.
- Send long batches of device configuration for the user to paste all at once.
- Automatically configure routers or push configuration through APIs.
- Skip steps because a command is familiar.
- Create elaborate automation before a manual baseline works.
- Turn ordinary learning steps into a production-hardening exercise.

When a file needs changing, identify the exact path and show the complete contents or a precise patch for the user to type in VS Code. The user prefers to work through VS Code Remote SSH for repository files where applicable. Confirm the actual project location before assuming a Windows or Linux path.

## Topology and configuration ownership

- The user operates the GNS3 canvas and manually creates/links devices.
- The user types router CLI configuration personally.
- Do not edit GNS3 project files, topology definitions or router configs unless explicitly asked.
- Do not change files under the original topology/ directory unless explicitly asked; it contains the earlier Containerlab topology.
- When the user explicitly asks for GitHub-side documentation or supporting-file changes, use the GitHub connector, preserve the current branch and report the exact files changed.
- Never commit proprietary appliance images or licensed software binaries. Store only sanitized configs, project metadata and documentation.

## Project scope and engineering style

- ORBIS runs on the main Windows PC, not Nimbus.
- GNS3 is now the primary interactive multi-vendor lab.
- The existing Orbis Ubuntu Hyper-V VM and Containerlab implementation remain available as a tested reference/automation environment. Do not assume Orbis is the GNS3 server.
- GNS3 GUI, controller, compute server and emulators are distinct roles. Record where devices actually run.
- GNS3 recommends its VM on Windows for QEMU appliances and complex topologies. Verify the current setup before changing compute placement.
- Cisco 7200 uses Dynamips; CSR1000v and MikroTik CHR use QEMU; FRR uses Docker in the current bench.
- Keep simulated data-plane links separate from physical/external Hyper-V networks.
- Never enable Windows Internet Connection Sharing or host routing as a shortcut.
- Do not attach real home or CELLNET networks without an explicitly scoped design.
- Use synthetic addressing, credentials, domains and traffic.

ORBIS is a personal learning lab, not a production ISP. Implement practical isolation and the tests needed for the current milestone, but do not spend time on exhaustive hardening, 99.999% uptime design or unrelated checks.

## Technical defaults

- Main host: Windows 11 on the user's main PC.
- Existing outer hypervisor: Hyper-V.
- Existing Linux lab VM: Ubuntu Server 24.04.5, 12 vCPU, fixed 16 GiB RAM, 200 GB dynamically expanding VHDX on E:.
- Primary interactive platform: GNS3.
- Classic Cisco IOS: Dynamips.
- Virtual appliances: QEMU.
- Lightweight routing/services: Docker, FRRouting and Linux.
- Containerlab remains available for reproducible container-based labs.
- Use existing private-use ASNs and synthetic ranges from docs/addressing-plan.md.
- Do not assume QEMU acceleration, project portability or compute-server placement without checking.

## Reporting and documentation

Use these status words accurately:

- **Proposed:** design only.
- **Configured:** configuration written, not necessarily active.
- **Running:** node or service is up.
- **Tested:** a test command was run and passed.
- **Verified:** result was checked against an explicit acceptance criterion.

After meaningful milestones, update docs/STATUS.md and docs/roadmap.md. Record actual outputs and limitations. Keep handovers concise, actionable and sufficient to resume in a new chat.

Never commit passwords, tokens, private keys, licensed image files, customer data, production secrets or sensitive packet captures.

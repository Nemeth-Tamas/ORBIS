# ORBIS contributor instructions

These instructions apply to human contributors and AI-assisted development sessions.

## Before doing work

1. Read README.md.
2. Read docs/STATUS.md.
3. Read the relevant sections of docs/architecture.md, docs/addressing-plan.md and docs/roadmap.md.
4. Treat the repository as the durable source of truth. Chat history is supplementary, not authoritative.
5. Distinguish clearly between proposed, configured, running, tested and verified.

## Interactive development workflow

The default workflow is VS Code Remote SSH into the Orbis Ubuntu VM:

1. The assistant explains the intended change and identifies the exact repository path.
2. The assistant provides the complete file contents, or a precise patch when a full replacement would be unnecessarily large.
3. The user applies the change in VS Code.
4. The assistant provides explicit terminal commands for validation and execution.
5. The user runs the commands and shares the actual output.
6. Only after validation are the changes committed and pushed.

The user may explicitly ask the assistant to make supporting-code and documentation changes directly on GitHub. In that case, use the GitHub connector, preserve the current branch, and report exactly which files changed.

The user prefers to author/type the Containerlab topology YAML personally. Do not modify files under topology/ unless the user explicitly asks you to change them. Supporting scripts, tests and documentation may be edited directly on GitHub when explicitly requested.

## Change discipline

- Prefer small, independently testable changes.
- Do not skip milestone acceptance criteria.
- Keep topologies, node configuration, addressing and experiment definitions in version control.
- Pin container image versions; use digests for important reproducibility-sensitive images where practical.
- Generate repetitive configuration from canonical inventory data rather than hand-maintaining inconsistent copies.
- Record exact commands and meaningful test output in the status or experiment documentation.
- Update docs/STATUS.md and docs/roadmap.md whenever implementation state changes.
- When handing work to another chat or contributor, leave the next action and outstanding questions in docs/STATUS.md.

## Isolation and safety rules

- ORBIS is a simulated network, not a production router or gateway.
- Never connect a simulated data-plane network to a physical/external Hyper-V switch.
- Never enable Windows Internet Connection Sharing, host routing or bridging as a shortcut for lab connectivity.
- Do not enable IP forwarding between the temporary provisioning adapter and the management or simulation planes.
- The provisioning WAN is temporary. Disconnect it before normal experiments.
- The management plane is for controlled administration only; it is not simulated Internet transit.
- Test both IPv4 and IPv6 egress isolation before declaring the lab isolated.
- Do not connect real home or CELLNET networks to ORBIS until a separately reviewed, explicitly scoped design exists.
- Use synthetic customers, credentials, domains and traffic.

## Secrets and data

Never commit passwords, API tokens, private keys, VPN secrets, real customer data, or unredacted production configuration. Use example files and placeholders. Check packet captures before sharing or committing them.

## Technical defaults

- Hyper-V on the main Windows PC is the outer hypervisor.
- Ubuntu Server 24.04 LTS is the lab host.
- Docker and Containerlab orchestrate the Linux-based network lab.
- FRRouting is the default routing implementation.
- MikroTik CHR is optional and must not block FRR milestones.
- Nested KVM support must be measured and verified inside the guest before relying on QEMU/KVM appliances.
- Use IPv4 and IPv6 deliberately; do not assume IPv4-only tests prove dual-stack correctness.

## Reporting

When reporting progress, use these states:

- **Proposed:** design only.
- **Configured:** configuration written, not necessarily active.
- **Running:** process or node is up.
- **Tested:** a test command was run and passed.
- **Verified:** the result was checked against an explicit acceptance criterion.

Never describe a proposed or merely configured feature as working.

# Proposal

## Why

The Linux 7.3 boot test logs deprecation notices for two netfilter options that K3OS builds in: the PPTP conntrack helper ("scheduled for removal") and the `dccp` match ("scheduled to be removed in 2027"). Nothing on a K3OS node uses either. The DCCP protocol stack no longer exists in the kernel, Kubernetes does not support DCCP, and a node is not a PPTP VPN gateway. Keeping them adds boot warnings and image size now, and will need rediscovering on every upgrade until upstream removes them. The project already disables the other helpers upstream flagged the same way (IRC, H.323, Amanda), but that decision is not written down anywhere an upgrade agent would find it.

## What Changes

- Disable `CONFIG_NF_CONNTRACK_PPTP`, `CONFIG_NF_NAT_PPTP` and `CONFIG_NETFILTER_XT_MATCH_DCCP` on both architectures, each with a `note` recording that it is deprecated upstream and unused by K3OS.
- Let the validator set the hidden dependent `CONFIG_NF_CT_PROTO_GRE` (selected only by PPTP) and any other dependent entries to `-`; do not hand-edit them.
- Add a decision rule for deprecated options: an enabled option that the kernel itself labels deprecated, and that K3OS does not use, is disabled with a note, instead of waiting for upstream removal.
- Document the rule in `docs/agent-workflow.md` and update the "Known boot noise" section, since the pptp and DCCP lines will no longer appear.

Out of scope: the other conntrack helpers (FTP, SIP, SANE, SNMP, TFTP, NetBIOS-NS stay as they are), `NET_IPGRE` (already `n`), and changing any option to `m`.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `agent-annotation-workflow`: adds a requirement for handling options the kernel marks as deprecated, which takes precedence over the "container networking is always enabled" rule for netfilter options that Kubernetes does not use.

## Impact

- `overlay/debian.k3os/config/annotations`: three symbols disabled, a few dependent hidden symbols rewritten by the validator.
- `docs/agent-workflow.md`: new deprecated-options guidance and a trimmed boot-noise list.
- `.claude/skills/kernel-upgrade/SKILL.md`: one line pointing at the new guidance.
- Boot test (`u-root-init`): no change; none of these symbols is checked.
- Runtime: workloads that pass PPTP VPN traffic through a node's NAT, or that match DCCP in iptables, would stop working. The maintainer confirmed that nothing does.

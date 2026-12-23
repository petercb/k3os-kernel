# Design

## Context

K3OS builds the PPTP conntrack helper, its NAT half and the `dccp` match as `y`. Upstream Ubuntu builds them as modules, and the Talos 7.3.8 reference matches K3OS. Facts checked in the 7.3.0 tree and the CI boot log (see proposal.md for motivation):

- `net/dccp` no longer exists, so the DCCP protocol cannot terminate on a node. The `dccp` match is marked DEPRECATED, defaults to `n`, and warns "scheduled to be removed in 2027".
- `NF_CONNTRACK_PPTP` is labelled "(deprecated)" and goes through the same `nf_conntrack_helper_deprecated()` notice as the IRC helper, which K3OS already disables along with H.323 and Amanda. `NF_NAT_PPTP` is a hidden tristate that defaults to the conntrack option. `NF_CT_PROTO_GRE` is a hidden bool selected only by PPTP.
- Conntrack helpers have not been auto-assigned since kernel 4.7, so PPTP would also need an explicit `CT --helper` rule that kube-proxy and the CNIs never add.
- GRE tunnelling is already off (`NET_IPGRE=n`, `IPV6_GRE=n`), so GRE conntrack has no other user.
- The boot test (`u-root-init`) does not check any of these symbols.
- Audit of every option the 7.3 Kconfig labels deprecated: `NFT_EXTHDR_DCCP` and `NET_KEY` are already `n`. `NETFILTER_XT_TARGET_NOTRACK` is only a module inherited from upstream and is an alias of `NETFILTER_XT_TARGET_CT`, which K3OS needs; it is left alone.

## Goals / Non-Goals

**Goals:**
- Remove the three unused deprecated options and the boot warnings they cause.
- Write the rule down so the next deprecation is handled the same way without a new investigation.

**Non-Goals:**
- Disabling other conntrack helpers that are not deprecated.
- Making any option a module.
- Touching `NOTRACK`, `CT` or GRE tunnelling options.

## Decisions

- **Disable (`n`), not module (`m`).** The maintainer confirmed that nothing depends on PPTP, and DCCP has no consumer at all. A module would still ship and be loadable for no benefit. Alternative kept in reserve: `m` for PPTP, if a need appears before upstream removal.
- **Edit only the three named symbols by hand.** `NF_NAT_PPTP` and `NF_CT_PROTO_GRE` follow from them; run `/validate-annotations.sh`, let it rewrite the dependents, and review the result with `git diff` rather than guessing the exact set.
- **Put the rule in `agent-annotation-workflow`, with a note on each annotation.** The note is the durable record (`grep deprecated` on the annotations lists what was disabled and why). Alternative rejected: a standalone policy document, which would drift from the workflow spec.
- **Phrase the rule as an exception to "container networking is always enabled".** The existing rule names netfilter explicitly, so without the carve-out an agent would re-enable these on the next upgrade because the Talos reference has them.
- **Keep the boot-noise list, trimmed.** Remove the pptp/DCCP bullet once they no longer appear; keep the rest.

## Risks / Trade-offs

- [A workload relies on PPTP passthrough or on an iptables `dccp` match] → the maintainer confirmed none; the change is a one-line revert per option in the annotations.
- [The reference config enables them, so a later upgrade may flip them back] → the new requirement and the note on each annotation say why they are off.
- [Validator output changes more than expected] → review the `git diff` of the annotations before committing; only the three options and their hidden dependents should change.

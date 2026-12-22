# Tasks

## 1. Disable the options

- [x] 1.1 Set `CONFIG_NF_CONNTRACK_PPTP`, `CONFIG_NF_NAT_PPTP` and `CONFIG_NETFILTER_XT_MATCH_DCCP` to `n` on amd64 and arm64 in `overlay/debian.k3os/config/annotations`, each with a `note<'deprecated upstream, unused by K3OS'>` line; run `/validate-annotations.sh` in the devcontainer until it exits 0; verify `git diff` shows only these three symbols and their hidden dependents (for example `NF_CT_PROTO_GRE` to `-`), no `CONFIG_CC_*` entries, and that a second run reports no annotation changes
- [x] 1.2 Confirm the generated config is right: in the devcontainer, check the resolved `.config` (or the validator output) has the three symbols unset on both architectures and `CONFIG_NETFILTER_XT_TARGET_CT` still `y`

## 2. Guidance

- [x] 2.1 Add a "Deprecated options" section to `docs/agent-workflow.md` describing the rule (disable unless used, add a note, flag the needed ones for review, how to find deprecated options: Kconfig prompts and boot notices), and remove the pptp/DCCP bullet from "Known boot noise"; verify `pre-commit run --all-files` passes and the section links and wording match the new requirement
- [x] 2.2 Add one line to `.claude/skills/kernel-upgrade/SKILL.md` pointing at the deprecated-options guidance; verify the frontmatter is unchanged and the skill still appears in a headless session's slash command list

## 3. Verification

- [ ] 3.1 Push the branch and let CircleCI build and boot-test both architectures; verify both pass and that the boot log no longer contains the pptp or DCCP deprecation notices (fetch step 106 with `circleci job output get <job> --step-num 106`)

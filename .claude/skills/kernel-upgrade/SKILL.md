---
name: kernel-upgrade
description: Upgrade the K3OS kernel to a new Ubuntu kernel release and reconcile the config annotations. Invoke explicitly with the new kernel parameters and the Siderolabs reference ref.
argument-hint: <kernel_version> <ubuntu_build> <ubuntu_name> <abi_version> <siderolabs-ref>
disable-model-invocation: true
---

Upgrade the kernel using the arguments: `$ARGUMENTS`
(kernel version, Ubuntu build, Ubuntu name, ABI version, then the Siderolabs git ref).
If any of the five is missing, ask for it before doing anything.

Read `docs/agent-workflow.md` and follow it step by step. It is the single source
for the procedure and for the hardware scope rules used to decide each option.
Do not rely on this summary instead of it:

1. `scripts/upgrade-kernel.sh` with the first four arguments, then rebuild the devcontainer.
2. `scripts/fetch-reference-configs.sh` with the fifth argument.
3. `/validate-annotations.sh` in the devcontainer.
4. Reconcile `overlay/debian.k3os/config/annotations` for each reported option.
5. Repeat 3 and 4 until validation exits 0.

Guardrails:

- Steps 1 and the rebuild need `yq` and Docker, so they run from a host terminal.
  If you are inside the devcontainer, ask the user to do them and continue from step 2.
- Stop and report instead of guessing if a command fails unexpectedly, the Ubuntu
  tag does not exist, or the reference kernel version is far from the target.
- Never edit generated `.config` files and never commit `CONFIG_CC_*` entries.
- Do not commit or push unless the user asks.
- Before listing anything as a regression, find out why it changed: read the
  symbol's `Kconfig` entry in the container (see "Interpreting the results" in
  `docs/agent-workflow.md`). Build numbers restart per kernel version, a `-`
  policy is usually an unmet dependency, and only `(NEW)` options are real decisions.
- Describe the diff from `git diff` and the validator's change summary, not from memory.
- If the boot test or the Kconfig shows a deprecation notice for an enabled option, apply "Deprecated options" in `docs/agent-workflow.md`: disable it unless K3OS uses it, add a note, and list needed ones for review.

Finish with a **Needs human review** list. Include every option that had no
reference entry and unclear scope, and every option you decided against the
reference config, each with the value you chose and why. If there are none,
say that no decisions need review.

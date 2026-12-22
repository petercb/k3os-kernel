# Agent workflow: kernel upgrade annotation reconciliation

When the kernel version is bumped, new config options appear and
`overlay/debian.k3os/config/annotations` must be reconciled. This document is
the procedure an agent (or developer) follows. Validation runs
non-interactively inside the `configmod` devcontainer so the loop
edit → validate → read result → edit needs no human input.

## Prerequisites

- Docker, `yq`, `git`, `curl` and the [`devcontainer` CLI](https://github.com/devcontainers/cli) on the host
  (or open the repository in VS Code / Kiro and use *Reopen in Container*).
- The devcontainer is running. Starting it builds the Dockerfile `configmod`
  target using the kernel parameters in `.circleci/config.yml`:

  ```bash
  devcontainer up --workspace-folder .
  ```

The repository is bind-mounted at `/root/project` inside the container, so
`tmp/` and `overlay/` are shared with the host. See [development.md](development.md)
for the human IDE flow.

An agent can run in either place:

- **On the host**: use `devcontainer exec --workspace-folder . <command>` for
  container commands (as in the steps below) and run the `scripts/` directly.
- **Inside the container** (e.g. an IDE terminal): run `/validate-annotations.sh`
  directly, and `scripts/fetch-reference-configs.sh` works too. `scripts/upgrade-kernel.sh`
  needs `yq`, which is only on the host, and the container must be rebuilt
  afterwards, so run it (and the rebuild) from a host terminal.

## Step 1: Upgrade the kernel version

Run on the host. `.circleci/config.yml` is the only place the version is
defined. The script checks that the Ubuntu kernel tag
`Ubuntu-<kernel_version>-<ubuntu_build>.<abi_version>` exists before writing:

```bash
scripts/upgrade-kernel.sh <kernel_version> <ubuntu_build> <ubuntu_name> <abi_version>
# e.g.
scripts/upgrade-kernel.sh 7.3.0 18 resolute 18
```

Then rebuild the devcontainer so it contains the new kernel source:

```bash
devcontainer up --workspace-folder . --remove-existing-container
```

## Step 2: Fetch the reference configs

The Siderolabs configs are a comparison baseline for new options. Siderolabs
tags use Talos version numbers, not kernel versions, so the git ref to use is
**given in the upgrade task instructions**. It is never stored in the
repository:

```bash
scripts/fetch-reference-configs.sh <siderolabs-ref>
# e.g. scripts/fetch-reference-configs.sh main
```

This writes `tmp/ref-config-amd64` and `tmp/ref-config-arm64` and prints each
file's `# Linux/... X.Y.Z Kernel Configuration` header. Confirm the kernel
version matches (or is close to) the one you are upgrading to.

## Step 3: Initial validation run

```bash
devcontainer exec --workspace-folder . /validate-annotations.sh
```

Inside the devcontainer shell this is just `/validate-annotations.sh`.

- Exit 0: annotations are clean. Done.
- Non-zero: the full output is printed. Look for `check-config:` lines (the
  symbol, whether it changed, and the policy) and `WARNING:` / `ERROR:` lines.

Notes on the script's behaviour:

- It validates the annotations file in your workspace, not a copy baked into
  the image, and writes the result back to
  `overlay/debian.k3os/config/annotations` after every run (compiler-specific
  entries removed). Review the result with `git diff`.
- The run never prompts and never reads standard input (upstream
  `updateconfigs` is non-interactive), so it works without a TTY.
  `NONINTERACTIVE=1` is still accepted but has no effect. If a non-default
  value is wanted, set it in the annotations.
- It ends with a summary of what the run changed in the annotations file
  (symbols added, removed or modified, or "none"), also when it fails. Edits you
  made before the run are not in that summary; use `git diff` for those.
- Differences in `CONFIG_CC_CAN_LINK*`, `CONFIG_CC_VERSION_TEXT`,
  `CONFIG_CC_HAS_MARCH_NATIVE` and `CONFIG_X86_NATIVE_CPU` depend on the host
  toolchain, not on the annotations. If they are the only differences the
  script prints a note and exits 0. Any other difference still fails.
- These entries must never be committed (pre-commit rejects them).

## Step 4: Reconcile annotations

For each option reported in the failure output:

1. Look it up in `tmp/ref-config-amd64` and `tmp/ref-config-arm64`.
2. Decide its value using the hardware scope rules below.
3. Add or update the entry in `overlay/debian.k3os/config/annotations`.

Annotation format (the file includes Ubuntu's `debian.master` annotations, so
only overrides live here):

```
CONFIG_SYMBOL    policy<{'amd64': 'y', 'arm64': 'n'}>
CONFIG_SYMBOL    note<'reason'>
```

Values: `y` built in, `n` disabled, `m` module, `-` not applicable / follow
upstream, or a quoted string for string and integer options.

## Step 5: Iterate

Re-run step 3 and repeat step 4 until the script exits 0. Then rebuild and
boot-test as usual (`./local-build.sh`, see `AGENTS.md`).

If the boot test fails with `Missing config CONFIG_X`, the symbol was usually
renamed or folded into another one (for example `CONFIG_CRYPTO_GHASH` became
`CONFIG_CRYPTO_LIB_GF128HASH` in 7.3). Check the reference configs and the
kernel `Kconfig`, then update the check in `u-root-init/main.go` (or the
per-arch files) rather than re-enabling a symbol that no longer exists.

## Interpreting the results

Check these before putting anything on the review list; each one was a wrong
conclusion in a real upgrade run:

- **Build numbers restart with each upstream kernel version.** `7.3.0-10.10`
  is newer than `7.0.0-14.14`. A lower build number is not a downgrade; confirm
  the tag exists (`upgrade-kernel.sh` does) and the kernel `Makefile`
  `VERSION`/`PATCHLEVEL` in the container is what you asked for.
- **A policy of `-` means the symbol is not set in the generated config**, not
  that it was removed or turned off by the validator. Find out which: read the
  symbol's `Kconfig` entry in `/usr/src/linux` (inside the container). Either a
  dependency is disabled (for example `SECURITY_LANDLOCK_LOG` depends on
  `SECURITY_LANDLOCK`, which K3OS sets to `n`), the symbol no longer exists
  upstream, or it is a new dependent entry. None of these is a regression by
  itself.
- **`(NEW)` prompts in the output are options that just became visible.** The
  run takes the default (usually `N`) and records it. These are the real
  decisions: compare each with the reference config and the scope rules, and
  list the ones that need a human.
- **Report what the run actually changed.** Use the change summary printed at
  the end of the validator, not memory, and do not say an entry was "kept" if
  `git diff` shows it changed.

## Deprecated options

When the kernel itself marks an option as deprecated, disable it instead of
waiting for upstream to remove it, unless K3OS uses it. This is an exception to
"container networking is always enabled", and only for netfilter options that
Kubernetes and the supported container networking do not use.

- **Find them.** Two places: the Kconfig prompt text, for example
  `grep -rniE "tristate .*deprecated|bool .*deprecated" --include='Kconfig*' net`
  in `/usr/src/linux` inside the container, then check each one in the effective
  config, which the kernel's annotations tool prints for one architecture (copy
  your workspace file into the tree first, as the validator does):

  ```bash
  cd /usr/src/linux
  cp /root/project/overlay/debian.k3os/config/annotations debian.k3os/config/annotations
  debian/scripts/misc/annotations --file debian.k3os/config/annotations \
      --arch amd64 --flavour k3os --export | grep -E "CONFIG_NF_CONNTRACK_PPTP[= ]"
  ```

  The other place is the boot log, with
  `grep -iE "deprecated|scheduled (for removal|to be removed)"` on the QEMU output.
- **Decide.** Unused: set `n` on both architectures and add
  `note<'deprecated upstream, unused by K3OS'>`. Still needed: leave it enabled
  and put it on the human review list with the reason and the announced removal
  date.
- **Dependents.** Hidden symbols that only the disabled option selected (for
  example `NF_CT_PROTO_GRE` and `NF_NAT_PPTP` under `NF_CONNTRACK_PPTP`) are
  rewritten by the validator; do not edit them by hand. When it changes an
  option's value it overwrites the note with `note<'TODO: update note'>`, so
  replace that with a real reason.
- **Removal is not an emergency.** When upstream finally removes a symbol, the
  validator rewrites its entry to `-` (as it did for `OPENVSWITCH_VXLAN` in 7.3);
  nothing breaks. Disabling early only removes the warning and the image size.

Done for 7.3: the PPTP conntrack helper and NAT, and the `dccp` match, are off.
`NETFILTER_XT_TARGET_NOTRACK` is also labelled deprecated but is only an alias of
the CT target K3OS needs, so it stays.

## Known boot noise

The QEMU boot test prints the whole kernel log. These lines appeared on a clean
7.3.0 boot (both architectures) and are not failures. Anything else matching
`warn|error|fail|taint|oops|call trace` is worth a look:

- `rv: Missing ext_sched_class, monitors may not work.` An upstream quirk of the
  runtime-verification deadline monitor (a kallsyms lookup fails). It does not
  depend on our annotations and only affects those optional monitors.
- `Some driver init banners are missing compared with an older boot` (for example
  sdhci, dw_mmc, netem). Usually upstream dropped the message, not the driver.
  Confirm with the annotation value and the reference config before assuming a
  config was lost.
- `virt/tdx: TDX not supported by the host platform`, `kvm_amd: PMU virtualization
  is disabled`, `efi: UEFI not found` and the audit, ACPI and IOMMU lines are
  properties of the emulated machine.

QEMU only exercises virtual hardware. Raspberry Pi and Rockchip drivers (for
example the DW MMC controller) are never probed by CI, so check a changed
annotation for them against the reference config instead.

## K3OS hardware scope rules

The kernel targets **commodity x86-64 hardware and ARM64 single-board
computers** (Raspberry Pi 4/5, Rockchip). Enterprise hardware, legacy
platforms and hardware needing a non-standard userspace are out of scope. Apply
these rules when deciding a value:

| Category | Decision |
|---|---|
| Commodity x86-64 (Intel/AMD desktop/server, common laptops) | Follow reference config |
| ARM64 SBCs: Raspberry Pi 4/5, Rockchip (RK3399, RK3588) | Follow reference config |
| Enterprise hardware (RAID controllers, proprietary NICs, mainframe) | Disable (`n`) |
| Legacy hardware (ISA, PCMCIA, old bus standards) | Disable (`n`) |
| Hardware requiring non-standard userspace (Android binder, etc.) | Disable (`n`) |
| Human interface devices (vendor HID drivers: keyboards, mice, gamepads, handhelds). Nodes run headless; at most a generic USB keyboard and monitor are attached for troubleshooting, which the generic HID drivers cover | Disable (`n`), even where the reference has `m` |
| Laptop and handheld platform drivers (vendor laptop/hotkey/EC drivers). Not a target deployment | Disable (`n`), even where the reference has `m` |
| Kubernetes primitives (cgroups v2, namespaces, overlayfs, netfilter) | Always enable (`y`) |
| Container networking (VXLAN, bridge, IPTables/NFTables) | Always enable (`y`), except deprecated netfilter options K3OS does not use (see Deprecated options) |
| Target SBC hardware drivers (V3D GPU, MMC, USB OTG) | Follow reference or existing annotations |
| New options with no reference entry and unclear scope | Use the reference config value; flag for human review |

## Interactive editing

For manual fine-grained changes with the `editconfigs` TUI, run
`./kernel-config.sh edit` **from the host** (not inside the devcontainer). That
workflow is unchanged.

# Design

## Context

The `Dockerfile` already has a `configmod` stage containing the Ubuntu kernel source and toolchain, and `files/configmod.sh` runs `updateconfigs` or `editconfigs` via `CONFIGMODE`. Annotations are baked into the image at build time (`COPY /overlay .` in `builder`), and `configmod.sh` currently copies the in-container annotations back to `/root/project` only on failure, which would overwrite workspace edits with the baked copy. `envvars` already parses `.circleci/config.yml` with `yq`. See proposal.md for motivation. No new images or build systems are introduced.

## Goals / Non-Goals

**Goals:**
- An agent can run validate, read the result, edit annotations and repeat without human interaction.
- The kernel version has one source of truth.

**Non-Goals:**
- Replacing or changing `kernel-config.sh` / `editconfigs`.
- Storing Siderolabs refs in the repo.
- Automated unit tests for the shell scripts (smoke tests only).

## Decisions

- **Reuse the `configmod` target** for the devcontainer rather than a separate image. Avoids duplicated work and drift.
- **Build args from `.circleci/config.yml` via `initializeCommand`**: `.devcontainer/initialize.sh` sources `envvars` and builds the `configmod` target itself (same `docker build` as `kernel-config.sh`, host arch, cache-from the published images), tagging it `k3os-kernel-configmod:devcontainer`; `devcontainer.json` uses `image:` with that tag. Alternatives rejected: exporting env from `initializeCommand` (child process, never reaches `${localEnv}`), and a docker-compose devcontainer with a generated `.env` (the devcontainer CLI's generated Dockerfile triggers a buildx bake filesystem-entitlement error). `yq` is already a host dependency.
- **Devcontainer drops into a shell**: `remoteUser: root`, `overrideCommand` left at its default (`true`) so the container idles instead of running the image `CMD`, `workspaceMount`/`workspaceFolder` set to `/root/project` (a bind mount), no `postStartCommand`. (`overrideCommand: false` would run the image `CMD` on start and exit, violating the no-auto-run requirement.) `CONFIGMODE=update` is already set in the image; `containerEnv` repeats it for clarity.
- **Rename `configmod.sh` to `validate-annotations.sh`** rather than add a wrapper: one code path and a self-describing agent entry point. Installed at `/validate-annotations.sh`; the `Dockerfile` `COPY` and `CMD` change, the stage name `configmod` does not. `kernel-config.sh` is unaffected because it uses the image `CMD` and `CONFIGMODE`. The script still handles `CONFIGMODE=edit`.
- **Sync annotations both ways on every run**: before running, copy `/root/project/overlay/debian.k3os/config/annotations` into the in-container tree (when the mount exists); after running, on success and failure, strip compiler-specific entries (existing `sed`) and copy back to the workspace. This fixes the existing behaviour where a failing run overwrote workspace edits with the baked-in copy and a passing run wrote nothing back.
- **Non-interactive prompts via `NONINTERACTIVE=1`**: feed `yes ""` to `debian/rules` through input redirection from a process substitution, not a pipeline. This accepts the Kconfig default for every prompt and avoids `pipefail` reporting the feeder's SIGPIPE (141) as failure. Annotations should still be edited explicitly when a non-default value is wanted.
- **Compiler-dependent symbols are not failures**: on some hosts (observed on an arm64 host cross-building amd64) `updateconfigs` always fails check-config on `CONFIG_CC_CAN_LINK*`, `CONFIG_CC_HAS_MARCH_NATIVE` and `CONFIG_X86_NATIVE_CPU`, which come from the upstream-included annotations and vary with the toolchain. The original `configmod.sh` failed identically. The script captures the output (`tee`, update mode only; edit mode needs a real TTY on stdout) and, when the only differences are those symbols and no other `check-config:`/`ERROR`/`make ***` line is present, prints a note and exits 0. Anything else still fails. Alternatives rejected: leaving the exit code as-is (agents must interpret noise) and `skip_checks` (hides real mismatches). The same symbols are stripped from the written-back annotations (existing behaviour).
- **Failure output**: make output is not suppressed; the full output is on stdout/stderr. Structured fields (symbol, arch, expected vs actual) depend on what `updateconfigs` prints and are not parsed.
- **Required build args, no Dockerfile defaults**: remove the default values for the five kernel parameters at the top of the `Dockerfile` (derived args such as `KERNEL_FULL_VERSION` and `KVER` stay) and add a fail-fast check early in the `base` stage (`: "${KERNEL_VERSION:?...}"` for each). Docker has no native required-ARG, and without a check an empty value surfaces late as an obscure error (or immediately as `FROM ubuntu:`). All existing callers already pass all five (`local-build.sh`, `kernel-config.sh`, the CircleCI `extra_build_args`), and the devcontainer passes them via task 1.2. Alternative considered: keep defaults and have `upgrade-kernel.sh` rewrite them; rejected because it leaves two sources of truth. This also makes a broken devcontainer args mechanism fail loudly instead of silently building the wrong kernel.
- **`fetch-reference-configs.sh <git-ref>`**: `curl --fail` for `kernel/build/config-amd64` and `config-arm64` from raw GitHub content for the ref, written to `tmp/` (already gitignored), printing the kernel header line. The ref is an argument because Siderolabs tags use Talos versions, not kernel versions.
- **`upgrade-kernel.sh <kernel_version> <ubuntu_build> <ubuntu_name> <abi_version>`**: `git ls-remote` the Launchpad repo for tag `Ubuntu-<kernel_version>-<ubuntu_build>.<abi_version>`, then a targeted in-place edit of the four parameters (read back and verified with `yq`; `yq -i` is not used for writing because it reformats the whole file, and macOS bash 3.2 rules out associative arrays). The tag is checked over `https://` rather than `git://`. `ubuntu_flavour` is excluded as it stays `generic`.
- **`docs/agent-workflow.md`** carries the five-step workflow and the hardware scope table (commodity x86-64 and ARM64 SBCs follow reference; enterprise, legacy, non-standard-userspace disabled; Kubernetes primitives and container networking always `y`; unclear options use the reference value and are flagged).

## Risks / Trade-offs

- [`yes ""` accepts defaults that may be wrong] → Annotations should be updated explicitly for any non-default value.
- [Copying annotations back on success changes `configmod.sh` behaviour for edit mode] → Verified by checking `kernel-config.sh edit` still persists edits (task 2.4).
- [`${localEnv}` resolution depends on the host environment seen by the devcontainer tool] → Verified by the devcontainer build smoke test (task 6.1).
- [Launchpad `git ls-remote` needs network access] → Script fails before modifying anything.
- [Siderolabs file layout (`kernel/build/config-*`) may change] → `curl --fail` surfaces a 404 clearly.

## Testing

Smoke tests only: build the `configmod` target with args from `envvars`; run validate against the current known-good annotations (expect exit 0); run fetch with `main`; run upgrade with current values (expect no diff).

# Proposal

## Why

Reconciling `overlay/debian.k3os/config/annotations` after a kernel version bump is a bulk, error-prone task that currently requires a human driving an interactive Docker session. An agent cannot do it unattended because there is no non-interactive validation loop, and the kernel version bump itself touches several values by hand.

## What Changes

- Add a `.devcontainer/` definition that builds the existing `configmod` Dockerfile target, with kernel build args derived from `.circleci/config.yml`.
- Rename `files/configmod.sh` to `files/validate-annotations.sh` (self-describing agent entry point) and extend it: sync annotations between the workspace and the in-container tree on every run, support a `NONINTERACTIVE=1` mode, and exit non-zero with readable output on failure. The `configmod` Dockerfile stage name is unchanged.
- Remove the kernel parameter defaults from the `Dockerfile`, making them required build args that fail fast when missing (**BREAKING** for anyone running a bare `docker build` without args; all in-repo callers already pass them).
- Add `scripts/upgrade-kernel.sh`: updates all kernel parameters in `.circleci/config.yml` in one step, after checking the Ubuntu kernel tag exists.
- Add `scripts/fetch-reference-configs.sh`: downloads Siderolabs reference configs at a caller-supplied git ref into `tmp/`.
- Add `docs/agent-workflow.md`: the upgrade workflow and the K3OS hardware scope rules agents apply when deciding config values.
- Keep `kernel-config.sh` and the interactive `editconfigs` workflow unchanged in behavior.

Hardware scope (applies to the agent workflow): commodity x86-64 and ARM64 SBCs (Raspberry Pi 4/5, Rockchip). Enterprise, legacy and non-standard-userspace hardware is out of scope.

## Capabilities

### New Capabilities
- `config-devcontainer`: a devcontainer for the configmod build environment, plus preservation of the host-side interactive `editconfigs` workflow.
- `annotation-validation`: non-interactive validation of the annotations file via `updateconfigs`, with agent-readable results.
- `kernel-version-management`: `.circleci/config.yml` as the single source of truth for kernel parameters, and a helper to upgrade them.
- `agent-annotation-workflow`: reference config retrieval, hardware scope rules, and documented agent procedure for annotation reconciliation.

### Modified Capabilities
<!-- None: openspec/specs/ is currently empty. -->

## Impact

- New files: `.devcontainer/devcontainer.json`, `.devcontainer/initialize.sh`, `scripts/upgrade-kernel.sh`, `scripts/fetch-reference-configs.sh`, `docs/agent-workflow.md`.
- Renamed/modified: `files/configmod.sh` → `files/validate-annotations.sh`; `Dockerfile` (`COPY`/`CMD` in the `configmod` stage, ARG defaults removed, fail-fast check); `AGENTS.md` references and the "bump the Dockerfile ARG defaults" instruction.
- Read but not changed: `envvars`, `.circleci/config.yml`; `kernel-config.sh` is unchanged and keeps working because it relies on the image `CMD` and `CONFIGMODE`.
- Host dependencies: `yq` (already required by `envvars`), `curl`, `git`.
- Converted from the Kiro spec in `docs/specs/kernel-config-devcontainer/`.

# Project Status

## Completed Features
- **[TASK-001] Fix failing boot validation tests for Linux 7.0**: Refactored test suite and fixed BCM2835 symbols.
- **[TASK-005] Dynamic Module Loading**: Integrated `pault.ag/go/modprobe` for automated driver loading during validation.
- **[TASK-007] Optimize firmware selection tool**: Replaced fragile bash script with precise Go-based `fw-selector` tool, validating against upstream WHENCE manifest.

- **[OpenSpec: kernel-config-devcontainer] Agent-driven annotation reconciliation**: Devcontainer for the `configmod` image, non-interactive `validate-annotations.sh` (renamed from `configmod.sh`), `upgrade-kernel.sh`, `fetch-reference-configs.sh`, and `docs/agent-workflow.md`. Kernel build parameters are now required Docker build args (no Dockerfile defaults).

## In Progress
- **Onboarding and Documentation** (TASK-000)
    - ✅ PRD.md
    - ✅ technical.md
    - ✅ architecture.mermaid
    - ✅ unit_testing_guideline.md
    - ✅ tasks.md
    - ✅ Final Review


## Pending
- [TASK-003] Add support for RPi 5
- [TASK-004] Add support for Rock 4/5

## Cancelled
- **[TASK-002] Bash to Taskfile conversion**: Migrating build and test logic from `build.sh` and `test-kernel.sh` to a unified `Taskfile.yml`.
- [TASK-XXX] Transition to Dev Containers extension (replacing `localbuildenv.sh`).

## Recently Completed
- [claude-code-devcontainer-support] Claude Code in the devcontainer with persistent sign-in, committed permissions, the `/kernel-upgrade` skill, and a validator that reports what it changed. Kernel upgraded to Ubuntu 7.3.0-10.10 as the end-to-end test.

## Known Issues
- None (TASK-007 resolved build log noise).

## Decision History
- **2026-12-21** [claude-code-devcontainer-support] — Claude Code is added through the devcontainer feature (needs the Node.js feature on Ubuntu resolute, where `nodejs` lacks `npm`), not the shared Dockerfile; `NONINTERACTIVE` is a documented no-op because `updateconfigs` never prompts; the upgrade skill is user-invoked only and defers to `docs/agent-workflow.md`.
- **2026-12-21** [kernel-config-devcontainer] — `.circleci/config.yml` is the sole source of kernel parameters (Dockerfile defaults removed, fail-fast on missing args); `configmod.sh` renamed to `validate-annotations.sh` and now syncs annotations with the workspace both ways; compiler-dependent check-config symbols are not treated as validation failures.
- **2026-05-08** [TASK-007] — Adopted precise Go-based mapping of CONFIG symbols to source files to eliminate false-positive firmware inclusions.
- **2026-04-27** — Initialized PROJECT_ONBOARDING_MODE to establish engineering rigor for the Linux 7.0 update.

## Next Steps

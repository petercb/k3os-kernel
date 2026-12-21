# Tasks

## 1. Devcontainer configuration

- [x] 1.1 Write `.devcontainer/devcontainer.json` (`image: k3os-kernel-configmod:devcontainer`, `workspaceMount` bind of the repo to `/root/project`, `workspaceFolder` `/root/project`, `containerEnv: CONFIGMODE=update`, `remoteUser: root`, default `overrideCommand` so the image `CMD` is not run); verify it parses as JSONC
- [x] 1.2 Write `.devcontainer/initialize.sh`, wired as `initializeCommand`, that sources `envvars` and builds the Dockerfile `configmod` target for the host arch with the five build args, tagging `k3os-kernel-configmod:devcontainer` (env exports from `initializeCommand` do not reach `${localEnv}`, and a compose devcontainer hits a buildx bake entitlement error); verify `shellcheck` passes and the build args used match `.circleci/config.yml`
- [x] 1.3 Verify opening the devcontainer drops into bash at `/root/project` without running `/validate-annotations.sh`
- [x] 1.4 Verify `kernel-config.sh edit` is unchanged (`git diff` shows no change to it) and still starts the TUI from the host
- [x] 1.5 Install `git` in the `configmod` stage and mark `/root/project` as a safe directory; verify `git status` works in `/root/project` via `devcontainer exec`

## 2. `validate-annotations.sh` (renamed from `configmod.sh`)

- [x] 2.1 `git mv files/configmod.sh files/validate-annotations.sh`; update the `Dockerfile` `COPY`/`CMD` to `/validate-annotations.sh` and the references in `AGENTS.md`; verify `grep -rn configmod.sh` finds no stale references outside `docs/specs/` and `docker build --target configmod` succeeds
- [x] 2.2 Copy workspace annotations into the in-container tree before running when `/root/project` is mounted; verify an edit made in the workspace after the image build is what `updateconfigs` validates
- [x] 2.3 After every run (success and failure) strip compiler-specific entries and copy annotations back to the workspace; verify a failing run keeps the workspace edits (not the baked copy) and a passing run writes back normalised content
- [x] 2.4 Add `NONINTERACTIVE=1`, feeding `yes ""` via redirection from a process substitution (no pipeline); verify a clean run exits 0 under `set -o pipefail` callers and that no prompt blocks; verify `kernel-config.sh edit` still works and persists edits
- [x] 2.5 Run `shellcheck` on the script and verify the known-good current annotations exit 0 (compiler-dependent check-config symbols are ignored, see design); verify a deliberately broken annotation exits non-zero with make output visible, then restore the file with `git checkout`
- [x] 2.6 Make the script `cd` to `${KERNEL_WORK}` before running; verify `NONINTERACTIVE=1 /validate-annotations.sh` run from `/root/project` via `devcontainer exec` exits 0

## 3. `scripts/fetch-reference-configs.sh`

- [x] 3.1 Create the script with exactly-one-argument validation; verify no-arg run prints usage and exits non-zero
- [x] 3.2 Fetch `kernel/build/config-amd64` and `config-arm64` from `siderolabs/pkgs` at the ref with `curl --fail` into `tmp/ref-config-*`, printing URLs and kernel header lines; verify with ref `main` that both files exist with a kernel config header
- [x] 3.3 `chmod +x`, run `shellcheck`, and verify a bogus ref exits non-zero

## 4. `scripts/upgrade-kernel.sh`

- [x] 4.1 Create the script with four-argument validation; verify wrong argument count prints usage and exits non-zero
- [x] 4.2 Check tag `Ubuntu-<kernel_version>-<ubuntu_build>.<abi_version>` via `git ls-remote` on the Launchpad repo before any write; verify a nonexistent version leaves `.circleci/config.yml` unchanged
- [x] 4.3 Update the four parameters in place with a targeted edit (not `yq -i`, which reformats the file) and print old → new summary plus the fetch-reference-configs reminder; verify running with current values yields no `git diff` on `.circleci/config.yml`
- [x] 4.4 `chmod +x` and run `shellcheck` on the script; verify it passes
- [x] 4.5 Remove the default values of `UBUNTU_NAME`, `KERNEL_VERSION`, `UBUNTU_BUILD`, `UBUNTU_FLAVOUR`, `ABI_VERSION` in the `Dockerfile`, add a fail-fast check in the `base` stage, and update `AGENTS.md` (build parameters and bump instructions); verify a build missing one arg fails naming it, a full-arg `docker build --target configmod` succeeds, and `local-build.sh`, `kernel-config.sh` and the CircleCI `extra_build_args` each pass all five args (checked by inspection; a full kernel compile is not run)
- [x] 4.6 Verify no kernel version is hardcoded anywhere except `.circleci/config.yml` (`grep` for the current version and build numbers outside it, excluding `docs/specs/` and `openspec/`)

## 5. `docs/agent-workflow.md`

- [x] 5.1 Document the five-step workflow with an example invocation per script, using `NONINTERACTIVE=1 /validate-annotations.sh` for validation; verify each documented command runs as written
- [x] 5.2 Document the hardware scope rules table and note the Siderolabs ref comes from upgrade task instructions and is not stored in config; verify the table covers every category in the agent-annotation-workflow spec
- [x] 5.3 Update `docs/status.md` for this feature and verify `pre-commit run --all-files` passes
- [x] 5.4 Document the macOS/IDE devcontainer flow for humans (`docs/development.md`, linked from `README.md`) and agents (`AGENTS.md`, `docs/agent-workflow.md`); verify each documented container command runs, and that the doc states which scripts need the host

## 6. Integration smoke test

- [x] 6.1 Build `docker build --target configmod` with args from `envvars` and verify it succeeds
- [x] 6.2 Run the full flow (upgrade with current values, fetch `main`, `NONINTERACTIVE=1 /validate-annotations.sh`) inside the devcontainer and verify exit 0 and no unintended diffs

## Workflow follow-up

- Remove or archive `docs/specs/kernel-config-devcontainer/` once this change is archived.
- Archive the change after review.

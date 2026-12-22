# AGENTS.md

Custom Ubuntu-based Linux kernel (currently 7.0, Ubuntu "resolute") for K3OS, built for AMD64 and ARM64. Kernel is built in Docker, boot-tested in QEMU, and released via CircleCI.

## Commands

```bash
./local-build.sh                 # docker build --target=output for host arch; artifacts land in dist/
./kernel-config.sh edit          # enter configmod container to interactively edit kernel config
./kernel-config.sh update        # re-sync annotations after an upstream Ubuntu kernel bump
pre-commit run --all-files       # shellcheck, yamllint, codespell, circleci config validate, annotations check
```

Kernel config work (annotations) runs in the `configmod` devcontainer (`.devcontainer/`); see `docs/development.md` and `docs/agent-workflow.md`:

```bash
# Inside the devcontainer (cwd /root/project; git is available):
/validate-annotations.sh      # exit 0 = clean; output says what to fix and ends with a summary of changes it made
# From the host (no shell inside the container needed):
devcontainer up --workspace-folder .
devcontainer exec --workspace-folder . /validate-annotations.sh
scripts/upgrade-kernel.sh <kernel_version> <ubuntu_build> <ubuntu_name> <abi_version>
scripts/fetch-reference-configs.sh <siderolabs-ref>   # -> tmp/ref-config-{amd64,arm64}
```

- Claude Code runs in the devcontainer too (permissions in `.claude/settings.json`). The user-invoked skill `/kernel-upgrade` runs the upgrade workflow; see "Using Claude Code in the container" in `docs/development.md`.
- Validation reads and rewrites `overlay/debian.k3os/config/annotations` in place; review with `git diff`. Never commit `CONFIG_CC_*` entries.
- `./kernel-config.sh edit` (interactive TUI) must run from a host terminal, not the devcontainer.
- Full kernel builds (`./local-build.sh`) run on the host, not in the devcontainer.

Go tools (`fw-selector/`, `u-root-init/`) are **separate Go modules** — run Go commands inside each directory:

```bash
cd fw-selector && go test ./...
cd fw-selector && go test -run TestName ./...        # single test
cd u-root-init && GOOS=linux GOARCH=arm64 go test ./...   # GOARCH=amd64 also valid
GOOS=linux golangci-lint run ./...                    # config: .golangci.yaml (govet shadow, gocognit<20, gofumpt, goimports)
gofumpt -w .
```

- `u-root-init` is Linux-only: on macOS you **must** set `GOOS=linux` (and `GOARCH`) for build/test/lint.
- On macOS dev machines, Go tooling lives in `/opt/homebrew/bin` and may not be on `PATH`.

## Architecture

- **Kernel config source of truth**: `overlay/debian.k3os/config/annotations` (Ubuntu-style annotations, multi-arch). Never edit generated `.config` files. Pre-commit rejects `CONFIG_CC_CAN_LINK`, `CONFIG_CC_CAN_LINK_STATIC`, `CONFIG_CC_VERSION_TEXT` in this file. Rules/control overlays are in `overlay/debian.k3os/{rules.d,control.d}`.
- **Multi-stage `Dockerfile`**: `base` → `buildpack` → `source` → `builder` → (`configmod` | `compile`) → `test` → `output`; `fw-selector` is built in its own `go-builder` stage. `configmod` is what `kernel-config.sh` runs (via `files/validate-annotations.sh`, `CONFIGMODE=edit|update`; agents run `/validate-annotations.sh` in the devcontainer, which never prompts).
- **Build parameters** (`kernel_version`, `ubuntu_build`, `ubuntu_flavour`, `ubuntu_name`, `abi_version`) are defined once as defaults in `.circleci/config.yml`; `envvars` reads them with `yq` and the scripts pass them as Docker build args. The `Dockerfile` has no defaults for them and fails fast if one is missing. Bump the kernel with `scripts/upgrade-kernel.sh <kernel_version> <ubuntu_build> <ubuntu_name> <abi_version>`, which checks the Ubuntu tag exists and edits only the CircleCI parameter defaults.
- **`fw-selector/`**: Go tool that maps enabled kernel `CONFIG_*` symbols to the firmware files they need, using the linux-firmware `WHENCE` manifest and kernel Makefiles, so the image ships only required firmware.
- **`u-root-init/`**: Go init program packed into a u-root initramfs. It runs as PID 1 inside QEMU and verifies kernel features (via `/proc`, `/sys`, kallsyms, modprobe). Per-arch checks are in `main_amd64.go` / `main_arm64.go`; `files/test_kernel.sh` boots the kernel under QEMU (60s timeout) and parses the log. When a boot test fails after a kernel bump, it is usually a renamed symbol/driver or a missing annotation entry.
- **CI**: feature branches build + test both arches; `master` runs go-semantic-release (draft release); tags do the full build and upload artifacts to the GitHub release.

## Conventions

- Conventional Commits (`feat:`, `fix:`, `docs:`, `ci:` …); main branch is `master`. Semantic-release derives versions from commit messages.
- `[ci skip]` is only for branches whose changes are docs/specs only, for example a branch that adds a spec without implementing it. On a feature branch that mixes docs and code, do not use it in any commit, including docs-only ones, so CI always runs against the final tree. CircleCI skips the pipeline for a push whose head commit message contains the marker anywhere, even in text that merely mentions it, so avoid writing it in commit messages on such branches.
- Project docs live in `docs/` (`status.md`, `technical.md`, `PRD.md`, `unit_testing_guideline.md`) and task tracking in `tasks/`; update `docs/status.md` when completing a task.
- `tmp/` and `dist/` are scratch/output and gitignored.

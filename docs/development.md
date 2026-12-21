# Development on macOS (and other hosts) with a devcontainer

The kernel's config tooling needs the Ubuntu kernel source tree and its build
toolchain, which only exist inside the Docker image. The repository ships a
devcontainer so you can work on kernel config from a VS Code-style IDE
(VS Code, VSCodium, Kiro) on macOS without running Docker commands by hand.
The same container is what AI agents use; see [agent-workflow.md](agent-workflow.md)
and [AGENTS.md](../AGENTS.md).

## What you get

- The Dockerfile `configmod` target, built for your host architecture
  (arm64 on Apple Silicon, with cross-compilers for the amd64 checks).
- The repository bind-mounted at `/root/project`, so edits in the IDE are
  immediately visible to the tooling and vice versa.
- `git` working on the mounted repo, so the IDE's source control works.
- `/validate-annotations.sh`, which validates and auto-corrects
  `overlay/debian.k3os/config/annotations`.

## Prerequisites (on the host)

- A Docker runtime (Docker Desktop, OrbStack, ...).
- `yq` (`brew install yq`). The devcontainer's `initializeCommand` runs on the
  **host** and reads `.circleci/config.yml` with it.
- An IDE with Dev Containers support (or the `devcontainer` CLI).

The kernel version and Ubuntu build come from `.circleci/config.yml`, the
single source of truth. Never edit them anywhere else; use
`scripts/upgrade-kernel.sh`.

## Open the project in the container

1. Open the repository folder in your IDE.
2. Run **Dev Containers: Reopen in Container**.

The first build takes several minutes (it installs the kernel build
dependencies and fetches the Ubuntu kernel source); later builds use the Docker
cache. The container starts idle, in `/root/project`. It does not run anything
automatically.

Without an IDE: `devcontainer up --workspace-folder .`, then
`devcontainer exec --workspace-folder . bash`.

Rebuild the container (**Dev Containers: Rebuild Container**) after changing the
kernel version, the Dockerfile, or `files/validate-annotations.sh`.

## Everyday flow

In a terminal inside the container:

```bash
/validate-annotations.sh
```

- Edit `overlay/debian.k3os/config/annotations` in the editor and re-run.
- The script validates your workspace copy and writes the result back to the
  same file, so review changes with `git diff`. After every run it also prints
  which symbols the run added, removed or modified (or that nothing changed).
- Exit 0 means clean. Non-zero means the printed `check-config:` / `ERROR:` lines
  say what to fix. Compiler-dependent symbols (`CONFIG_CC_CAN_LINK*` and a few
  others) are ignored; see agent-workflow.md.
- The update run never prompts and does not read standard input, so no flag is
  needed. `NONINTERACTIVE=1` is still accepted but has no effect.

## Using Claude Code in the container

The devcontainer installs the Claude Code CLI (via the official devcontainer
feature, plus the Node.js feature it needs). In a terminal inside the container:

```bash
claude
```

- **Sign in once.** The first run asks you to log in. Claude's state lives in
  `/root/.claude` (`CLAUDE_CONFIG_DIR`), which is a per-project Docker volume
  named `<project folder>-claude-config`, so the login survives container
  rebuilds. It holds your credentials; remove it with
  `docker volume rm k3os-kernel-claude-config` (with the container stopped) to
  sign out everywhere.
- **Permissions.** `.claude/settings.json` is committed. Without prompting it
  allows `/validate-annotations.sh` (also through `devcontainer exec`),
  `devcontainer up`, `scripts/fetch-reference-configs.sh`,
  `scripts/upgrade-kernel.sh` and read-only git (`status`, `diff`, `log`,
  `show`). It asks before `git push` and refuses force pushes and reading
  `.env` files. These are guardrails, not a security boundary; the container
  holds no git credentials. Personal overrides go in
  `.claude/settings.local.json`, which git ignores.
- **Kernel upgrades.** `/kernel-upgrade <kernel_version> <ubuntu_build>
  <ubuntu_name> <abi_version> <siderolabs-ref>` runs the procedure in
  [agent-workflow.md](agent-workflow.md) and ends with a list of decisions that
  need human review. It only runs when you invoke it. The version bump and the
  container rebuild need `yq` and Docker, so start the session from a host
  terminal (`claude` in the repository), not inside the container.

## Interactive config editing

The `editconfigs` TUI needs a real terminal and is **not** run in the
devcontainer. Run it from a terminal on the host:

```bash
./kernel-config.sh edit
```

## Upgrading the kernel

Follow [agent-workflow.md](agent-workflow.md). Humans and agents use the same
steps: `scripts/upgrade-kernel.sh`, rebuild the container,
`scripts/fetch-reference-configs.sh <ref>`, then validate and reconcile.

## Troubleshooting

- **Build fails in `initializeCommand`**: it runs on the host, so `docker` and
  `yq` must be installed there.
- **A build error says a `*_build_arg_is_required`**: the Dockerfile has no
  defaults for the kernel parameters. Build through the devcontainer,
  `local-build.sh` or `kernel-config.sh`, which pass them from
  `.circleci/config.yml`.
- **`git` says the directory is not safe**: rebuild the container; the image
  marks `/root/project` as a safe directory.
- **Full kernel builds** are not done in the devcontainer. Use `./local-build.sh`
  on the host.

# config-devcontainer Specification

## Purpose

Provides a devcontainer that gives developers and agents the configmod kernel build environment without manual Docker commands, while preserving the host-side interactive config editing workflow.

## Requirements

### Requirement: Devcontainer builds the configmod target
The devcontainer SHALL build from the repository `Dockerfile` using the `configmod` target and mount the repository root at `/root/project`.

#### Scenario: Image built from existing target
- **WHEN** the devcontainer is built
- **THEN** it uses the `configmod` target of the root `Dockerfile` and the workspace is available at `/root/project`

### Requirement: Build arguments derived from CircleCI config
The devcontainer SHALL pass `KERNEL_VERSION`, `UBUNTU_BUILD`, `UBUNTU_FLAVOUR`, `UBUNTU_NAME` and `ABI_VERSION` to the Docker build, derived from `.circleci/config.yml` rather than duplicated.

#### Scenario: Args match pipeline parameters
- **WHEN** the devcontainer is built
- **THEN** each build argument equals the corresponding `.circleci/config.yml` pipeline parameter

### Requirement: Default update mode without auto-run
The devcontainer SHALL set `CONFIGMODE=update` by default and SHALL NOT run `/validate-annotations.sh` on start; it SHALL provide an interactive shell.

#### Scenario: Container starts idle
- **WHEN** the devcontainer starts
- **THEN** the user lands in an interactive shell and `/validate-annotations.sh` has not been executed

#### Scenario: Default mode is update
- **WHEN** `/validate-annotations.sh` is run with no arguments inside the devcontainer
- **THEN** it executes `updateconfigs`

### Requirement: Git available in the devcontainer
The devcontainer image SHALL include `git` and SHALL allow it to operate on the mounted workspace, so editor integrations such as VS Code and VSCodium work.

#### Scenario: Git works on the workspace
- **WHEN** `git status` is run in `/root/project` inside the devcontainer
- **THEN** it reports the repository status without a missing-command or ownership error

### Requirement: Host architecture by default
The devcontainer SHALL target the host machine's architecture (`amd64` or `arm64`) by default.

#### Scenario: Apple Silicon host
- **WHEN** the devcontainer is built on an arm64 host
- **THEN** the image is built for `arm64`

### Requirement: Interactive editconfigs preserved
The existing `kernel-config.sh` script SHALL continue to work unchanged for interactive `editconfigs` sessions run from the host, and the devcontainer SHALL NOT replace or conflict with it.

#### Scenario: Interactive edit from host
- **WHEN** a developer runs `kernel-config.sh edit` on the host
- **THEN** the interactive TUI opens exactly as before the devcontainer was added

### Requirement: Documented IDE workflow
The repository SHALL document, for both human developers and agents, how to use the devcontainer from a VS Code-style IDE on macOS: prerequisites, opening the container, running validation, and which steps (interactive editing, kernel upgrade, full builds) run on the host instead.

#### Scenario: Human developer onboarding
- **WHEN** a developer reads `docs/development.md`, linked from `README.md`
- **THEN** they can open the project in the container and validate annotations without other instructions

#### Scenario: Agent discovery
- **WHEN** an agent reads `AGENTS.md`
- **THEN** it finds the commands to validate annotations from inside the container and from the host, and the host-only steps

### Requirement: Claude Code available in the devcontainer
The devcontainer SHALL provide the Claude Code CLI so that an agent session can run inside the container, next to the kernel tooling, without extra installation steps.

#### Scenario: Claude Code runs in the container
- **WHEN** a developer runs `claude --version` in a terminal inside a freshly built devcontainer
- **THEN** it prints a version and exits 0

#### Scenario: Existing behavior preserved
- **WHEN** the devcontainer is built with Claude Code included
- **THEN** it still starts idle, opens in `/root/project`, and `git status` works there

### Requirement: Claude Code configuration persists across rebuilds
The devcontainer SHALL keep Claude Code's authentication, settings and session history in a named volume that survives container rebuilds, and SHALL point Claude Code at it with `CLAUDE_CONFIG_DIR`.

#### Scenario: Login survives a rebuild
- **WHEN** a user signs in to Claude Code in the container, then rebuilds the container
- **THEN** Claude Code starts signed in and does not repeat first-launch setup

#### Scenario: Volume is project-specific
- **WHEN** two different projects each use their own devcontainer
- **THEN** each uses its own named volume, so configuration is not shared between them

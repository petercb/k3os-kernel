# Spec Delta

## Purpose

Provides a devcontainer that gives developers and agents the configmod kernel build environment without manual Docker commands, while preserving the host-side interactive config editing workflow.

## ADDED Requirements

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

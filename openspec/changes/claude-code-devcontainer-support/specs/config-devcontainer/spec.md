# Spec Delta

## ADDED Requirements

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

# claude-code-project-config Specification

## Purpose

Gives Claude Code sessions in this repository a committed, reviewable setup: sensible command permissions and a packaged procedure for the kernel upgrade, so agent work needs fewer prompts and follows the project's rules.

## Requirements

### Requirement: Project permission settings
The repository SHALL contain a committed `.claude/settings.json` that allows the annotation validation, reference-config fetch and kernel upgrade commands and read-only git commands without prompting, requires confirmation for `git push`, and denies force pushes and reads of secret files.

#### Scenario: Validation without a prompt
- **WHEN** an agent runs `/validate-annotations.sh`, or the same command through `devcontainer exec`
- **THEN** Claude Code runs it without asking for permission

#### Scenario: Push needs confirmation
- **WHEN** an agent attempts `git push`
- **THEN** Claude Code asks the user before running it

#### Scenario: Force push and secrets denied
- **WHEN** an agent attempts a force push or to read an environment or secrets file
- **THEN** Claude Code refuses

#### Scenario: Local overrides stay local
- **WHEN** a developer creates `.claude/settings.local.json`
- **THEN** it is ignored by git

### Requirement: Kernel upgrade skill
The repository SHALL provide a project skill, `kernel-upgrade`, that a user invokes explicitly with the new kernel parameters and the Siderolabs reference git ref, and that carries out the upgrade workflow documented in `docs/agent-workflow.md`, which remains the single source of the procedure and the hardware scope rules.

#### Scenario: Invoked with parameters
- **WHEN** a user runs the skill with the kernel version, Ubuntu build, Ubuntu name, ABI version and Siderolabs ref
- **THEN** the agent follows the documented steps: upgrade, fetch reference configs, validate, reconcile and iterate until validation passes

#### Scenario: Not started automatically
- **WHEN** a user asks Claude Code something unrelated to a kernel upgrade
- **THEN** the skill is not loaded or run on its own

### Requirement: Human review list
When the upgrade skill finishes, the agent SHALL present a list of the annotation decisions that need human review: options with no reference entry and unclear scope, and options decided against the reference config.

#### Scenario: Unclear option flagged
- **WHEN** the agent sets an option that has no reference entry and unclear scope
- **THEN** that option appears in the final review list with the value chosen and the reason

#### Scenario: Nothing to review
- **WHEN** every option was decided from the reference config or the scope rules
- **THEN** the final report says no decisions need review

### Requirement: Claude Code setup documented
The repository SHALL document the Claude Code setup, including how to sign in inside the devcontainer, what the committed permissions allow, and how to invoke the upgrade skill.

#### Scenario: Developer finds the setup
- **WHEN** a developer reads `docs/development.md`
- **THEN** it explains using Claude Code in the devcontainer and links to the upgrade workflow

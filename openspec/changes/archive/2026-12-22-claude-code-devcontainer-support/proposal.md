# Proposal

## Why

The archived `kernel-config-devcontainer` change made annotation work possible for agents, but Claude Code still has to be installed and signed in by hand, prompts for every validation command, and has no packaged procedure for the kernel upgrade. Testing that change also showed the validator's `NONINTERACTIVE=1` mode does nothing: upstream `updateconfigs` maps to the non-prompting `syncconfig` target, and a run with stdin closed behaves identically. What an agent actually lacks is a view of what the auto-correction changed in the annotations.

## What Changes

- Run Claude Code inside the devcontainer (via the Anthropic devcontainer feature) and persist its login and settings across rebuilds with a named volume and `CLAUDE_CONFIG_DIR`.
- Commit a project `.claude/settings.json`: allow the validate, fetch-reference and upgrade commands and read-only git, ask before `git push`, deny force pushes and secret files.
- Add a user-invoked project skill, `kernel-upgrade`, that drives the upgrade workflow from `docs/agent-workflow.md` and ends with a list of decisions needing human review.
- Correct the validator: drop the ineffective `yes ""` input feeder (keep `NONINTERACTIVE=1` accepted as a no-op) and print a summary of the annotation changes each run made. This replaces the originally proposed "report auto-answered prompts", since update mode has no prompts.
- Update the docs to the simpler command (`/validate-annotations.sh`) and describe the Claude Code setup.

## Capabilities

### New Capabilities
- `claude-code-project-config`: committed Claude Code project settings (permissions) and the kernel-upgrade skill, plus their documentation.

### Modified Capabilities
- `config-devcontainer`: adds Claude Code availability in the container and persistence of its configuration.
- `annotation-validation`: corrects the non-interactive requirement to match upstream behavior, and adds an annotation change report.

## Impact

- `.devcontainer/devcontainer.json` (feature, volume mount, `CLAUDE_CONFIG_DIR`); possible fallback Dockerfile if the feature does not work on this image.
- `files/validate-annotations.sh` and therefore the `configmod` image (shared with `kernel-config.sh` and CI builds of that target).
- New: `.claude/settings.json`, `.claude/skills/kernel-upgrade/SKILL.md`; `.gitignore` gains `.claude/settings.local.json`.
- Docs: `docs/development.md`, `docs/agent-workflow.md`, `AGENTS.md`.
- Network: the feature is pulled from `ghcr.io` when the devcontainer is built.

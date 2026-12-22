# Design

## Context

The devcontainer is image-based: `.devcontainer/initialize.sh` builds the `configmod` target and `devcontainer.json` runs it idle (see the archived `kernel-config-devcontainer` change). The `configmod` image is also used by `kernel-config.sh` and CI, so Claude Code belongs in the devcontainer layer, not the shared Dockerfile stage. `remoteUser` is `root`. See proposal.md for motivation.

Facts verified while planning:
- Upstream `debian/scripts/misc/kernelconfig` maps `updateconfigs` to the kernel `syncconfig` target, which does not prompt; only `genconfigs` (`oldconfig`) and `editconfigs` are interactive.
- Running `/validate-annotations.sh` with no `NONINTERACTIVE` and stdin closed gives identical `check-config` output, exit status and note as with `NONINTERACTIVE=1`.
- Claude Code project skills are `.claude/skills/<name>/SKILL.md` with frontmatter fields including `description`, `argument-hint` and `disable-model-invocation`. Permission rules are `Tool(specifier)` with `*` wildcards, evaluated deny, then ask, then allow.

## Goals / Non-Goals

**Goals:**
- An agent session in the container works with no manual install, survives rebuilds, and prompts only for risky actions.
- The upgrade procedure has one source of truth (`docs/agent-workflow.md`).
- The validator tells the caller what it changed.

**Non-Goals:**
- Sandboxing or network firewalling of the container beyond what the devcontainer already gives.
- Changing `kernel-config.sh`, CI, or the `output` image.
- Auto-invoking the upgrade skill.

## Decisions

- **Claude Code via the devcontainer feature** `ghcr.io/anthropics/devcontainer-features/claude-code:1.0`, declared in `devcontainer.json`. It keeps the shared Dockerfile untouched. *Risk:* features make the devcontainer CLI generate its own Dockerfile (this is what broke the compose attempt through a buildx bake permission error); an image-based config should use a plain build, and this was tested on the real image: it builds without the bake error. *Finding:* the feature requires Node.js and npm, but on Ubuntu "resolute" its own apt fallback installs `nodejs` without `npm` and fails, so `ghcr.io/devcontainers/features/node:1` is added alongside it (as the feature's error message recommends). *Fallback if this breaks:* a thin `.devcontainer/Dockerfile` (`FROM k3os-kernel-configmod:devcontainer` plus the official install script), referenced from `devcontainer.json`. Alternative rejected: installing Claude Code in the `configmod` stage, which would bloat the image used by CI and `kernel-config.sh`.
- **Persistence:** a named volume `${localWorkspaceFolderBasename}-claude-config` mounted at `/root/.claude`, and `CLAUDE_CONFIG_DIR=/root/.claude` in `containerEnv` (next to `CONFIGMODE`). Without `CLAUDE_CONFIG_DIR` the `.claude.json` file stays outside the volume and first-launch setup repeats after every rebuild. The per-project name avoids sharing credentials across projects.
- **Permissions in `.claude/settings.json`:**
  - allow: `Bash(/validate-annotations.sh*)`, `Bash(NONINTERACTIVE=1 /validate-annotations.sh*)`, `Bash(devcontainer up --workspace-folder . *)` (the documented rebuild after a version bump, which also matches the bare command), `Bash(devcontainer exec --workspace-folder . *validate-annotations.sh*)`, `Bash(scripts/fetch-reference-configs.sh *)`, `Bash(scripts/upgrade-kernel.sh *)`, `Bash(git status *)`, `Bash(git diff *)`, `Bash(git log *)`, `Bash(git show *)` (the space before the trailing `*` keeps `git logfoo` from matching).
  - ask: `Bash(git push*)`.
  - deny: `Bash(git push --force*)`, `Bash(git push -f*)`, `Read(./.env)`, `Read(./.env.*)`.
  - These are guardrails, not a security boundary: Bash patterns can be sidestepped (for example `git -C . push` does not match `git push *`). The real boundary is the container, which holds no git credentials. `.claude/settings.local.json` is gitignored. Allow rules only take effect once each user trusts the folder.
  - `upgrade-kernel.sh` is allowed because it only edits `.circleci/config.yml` after a tag check and the diff is reviewed in git.
- **Skill `kernel-upgrade`:** `disable-model-invocation: true` so a config-changing workflow only runs when a user asks, with an `argument-hint` for the five inputs. The body is thin: it tells the agent to read `docs/agent-workflow.md` and follow it, and adds only agent-specific guardrails (stop and report on unexpected failures, never commit `CONFIG_CC_*` entries, finish with the human-review list). Duplicating the scope table in the skill was rejected to avoid drift.
- **Validator correction:** remove the `yes ""` feeder and the process substitution (it never had an effect). Keep accepting `NONINTERACTIVE=1` as a documented no-op so existing commands and docs do not break. Docs switch to the plain `/validate-annotations.sh`; the permission allow rule covers both forms.
- **Annotation change report:** snapshot the workspace annotations before the sync-in, and after the final write-back diff the two by symbol (first field of each line), printing added, removed and modified symbols or "no changes". Printed on both success and failure, after the compiler-symbol tolerance logic and before exit. Computed from the files the script already holds, so it does not depend on git being clean or on parsing make output.

## Risks / Trade-offs

- [Feature fails on this image or needs extra dependencies such as node] → test in the first task; fall back to the thin Dockerfile.
- [Allow rules train users to expect fewer prompts than other branches would give] → rules are committed and reviewable, and `ask`/`deny` entries cover push and secrets.
- [Per-project volume holds credentials] → documented; it is a local Docker volume and is removed with `docker volume rm`.
- [Removing the feeder changes a recently archived behavior] → verified by an identical-output check with stdin closed, and the flag stays accepted.

# Tasks

## 1. Claude Code in the devcontainer

- [x] 1.1 Add the `ghcr.io/anthropics/devcontainer-features/claude-code:1.0` feature (plus the `ghcr.io/devcontainers/features/node:1` feature it needs) to `.devcontainer/devcontainer.json` and run `devcontainer up --workspace-folder . --remove-existing-container`; verify the build succeeds without a buildx bake error and `devcontainer exec --workspace-folder . claude --version` exits 0
- [x] 1.2 (not needed: 1.1 passed with the Node.js feature) Only if 1.1 fails: add a thin `.devcontainer/Dockerfile` (`FROM k3os-kernel-configmod:devcontainer` plus the official Claude Code install) and reference it from `devcontainer.json`; verify `claude --version` works and record the reason in design.md. If 1.1 passes, mark this task done noting it was not needed
- [x] 1.3 Add the per-project named volume at `/root/.claude` and `CLAUDE_CONFIG_DIR=/root/.claude` to `devcontainer.json`; verify a marker file written under `/root/.claude` survives `--remove-existing-container` and `~/.claude.json` is inside the volume
- [x] 1.4 Verify existing behavior is unchanged: container starts idle (no `/validate-annotations.sh` process), opens in `/root/project`, `git status` works, and `/validate-annotations.sh` still exits 0

## 2. Validator: remove no-op feeder, add change report

- [x] 2.1 Remove the `yes ""` feeder and process substitution from `files/validate-annotations.sh`, keeping `NONINTERACTIVE=1` accepted as a no-op; run `shellcheck` and verify output and exit status are identical with and without the variable and with stdin closed (`< /dev/null`)
- [x] 2.2 Snapshot the workspace annotations before sync-in and print an added/removed/modified summary by symbol (or "not changed") after write-back, on success and failure; verify the report function on fabricated before/after files (added, modified, removed, none), end to end that an unmodified file reports "not changed" and a probe line the validator reformats is reported as modified (restore with `git checkout`), and that a failing run still prints it
- [x] 2.3 Update `docs/agent-workflow.md`, `docs/development.md` and `AGENTS.md` to use `/validate-annotations.sh` without `NONINTERACTIVE`, note the flag is a no-op, and describe the change report; verify each documented command runs as written

## 3. Claude Code project config

- [x] 3.1 Add `.claude/settings.json` with the allow/ask/deny rules from design.md and add `.claude/settings.local.json` to `.gitignore`; verify the JSON parses, that every command form used in the docs matches an allow rule (check with a small script), and `git check-ignore .claude/settings.local.json` succeeds
- [x] 3.2 Add `.claude/skills/kernel-upgrade/SKILL.md` (`disable-model-invocation: true`, `argument-hint`, body pointing to `docs/agent-workflow.md`, guardrails, and the human-review list requirement); verify the frontmatter uses only documented fields, the referenced doc path exists, and that the skill appears in Claude Code's `/` menu in a session opened in the repo
- [x] 3.3 Dry-run the skill headlessly with the current kernel parameters and Siderolabs ref `main` (an idempotent upgrade); verify it runs without permission prompts, ends with the review list (or "nothing to review"), and leaves `git status` showing no unintended changes. Result: ran upgrade and fetch with no prompts, then stopped on its own guardrail because `main` (Linux 7.3.10) is far from 7.0.0; tree clean. The validate/reconcile loop is exercised by 5.2


## 4. Documentation

- [x] 4.1 Add a Claude Code section to `docs/development.md` (sign in inside the container, what the committed permissions allow, per-project volume and how to remove it, invoking the upgrade skill) and a pointer in `AGENTS.md`; verify the links resolve and `pre-commit run --all-files` passes
- [x] 4.2 Update `docs/status.md` for the change; verify `pre-commit run --all-files` passes

## 5. Integration check

- [x] 5.1 From a fresh `devcontainer up --remove-existing-container`: verify `claude --version`, sign-in persistence across one more rebuild, `/validate-annotations.sh` exits 0 and prints the change report, and no files outside the intended set changed (`git status`) Result: all pass; sign-in persistence was verified with a marker file and `.claude.json` inside the volume, not an interactive login (needs the user)
- [x] 5.2 Run `/kernel-upgrade 7.3.0 10 resolute 10 v1.15.0` (Siderolabs Talos v1.15.0, Linux 7.3.8) as the real end-to-end test of the skill; verify the version bump, validation exits 0, the review list is produced, and CI builds and boot-tests the result; record what the run revealed about the docs and skill Result: the skill ran the full loop unattended (23 turns, validation exits 0, idempotent) but its review list had three wrong conclusions (build number "downgrade", unmet-dependency `-` entries called regressions, an edit described as kept); fixed in `docs/agent-workflow.md` ("Interpreting the results") and the skill. CI result recorded after the PR run.

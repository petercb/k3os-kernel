# annotation-validation Specification

## Purpose

Lets an agent validate and auto-correct kernel config annotations non-interactively and determine pass or fail and failure details from the command's exit code and output.

## Requirements

### Requirement: Validation command
The system SHALL provide a self-describing validation command, `/validate-annotations.sh`, in the configmod image that runs `updateconfigs` by default (`CONFIGMODE=update`).

#### Scenario: Run validation
- **WHEN** `/validate-annotations.sh` is run inside the devcontainer
- **THEN** `updateconfigs` is executed

#### Scenario: Run from the workspace directory
- **WHEN** `/validate-annotations.sh` is run from the devcontainer's working directory (`/root/project`) rather than the kernel source tree
- **THEN** it still validates the annotations and does not fail on missing paths

#### Scenario: Interactive edit mode still supported
- **WHEN** the image is run with `CONFIGMODE=edit`, as `kernel-config.sh` does
- **THEN** `editconfigs` runs as before

### Requirement: Validate current workspace annotations
The validation command SHALL validate the annotations file currently in the mounted workspace, not a copy baked into the image at build time.

#### Scenario: Edited after image build
- **WHEN** `overlay/debian.k3os/config/annotations` is edited in the workspace after the image was built, then validation is run
- **THEN** the edited content is what `updateconfigs` validates

### Requirement: Exit status reflects outcome
The validation command SHALL exit 0 when `updateconfigs` succeeds and SHALL exit non-zero when it fails, without suppressing the make output, so the failure reason is visible to the caller.
Check-config differences that are only compiler-dependent symbols SHALL NOT count as failure.

#### Scenario: Clean annotations
- **WHEN** `updateconfigs` completes successfully
- **THEN** the command exits 0

#### Scenario: Failing annotations
- **WHEN** `updateconfigs` fails
- **THEN** the command exits non-zero and the full make output is available on stdout/stderr

#### Scenario: Only compiler-dependent differences
- **WHEN** `updateconfigs` fails and the only check-config differences are the host-toolchain-dependent symbols `CONFIG_CC_CAN_LINK`, `CONFIG_CC_CAN_LINK_STATIC`, `CONFIG_CC_VERSION_TEXT`, `CONFIG_CC_HAS_MARCH_NATIVE` and `CONFIG_X86_NATIVE_CPU`
- **THEN** the command prints a note that they were ignored and exits 0

#### Scenario: Compiler-dependent differences alongside real ones
- **WHEN** `updateconfigs` fails with those symbols and any other check-config difference or error
- **THEN** the command exits non-zero

### Requirement: Annotations written back to workspace
After every run, successful or failed, the command SHALL write the resulting annotations, including removal of compiler-specific entries, to `overlay/debian.k3os/config/annotations` in the mounted workspace, and SHALL NOT replace the workspace file with an older copy.

#### Scenario: Compiler entries stripped on failure
- **WHEN** `updateconfigs` fails
- **THEN** the workspace annotations contain the user's edits with compiler-specific entries removed

#### Scenario: Normalised on success
- **WHEN** `updateconfigs` succeeds and rewrites the annotations
- **THEN** the workspace annotations contain the rewritten content

### Requirement: Annotation change report
After every run in update mode, the validation command SHALL print a summary of how the run changed the workspace annotations file, listing the symbols added, removed and modified, or stating that nothing changed, so the caller does not need git to see what auto-correction did.

#### Scenario: Run changed the annotations
- **WHEN** a run rewrites the workspace annotations so that `CONFIG_EXAMPLE` is added and another symbol's policy is modified
- **THEN** the output ends with a summary naming `CONFIG_EXAMPLE` as added and the other symbol as modified

#### Scenario: Run changed nothing
- **WHEN** a run leaves the workspace annotations identical to what it started with
- **THEN** the output states that the annotations were not changed

#### Scenario: Failed run
- **WHEN** a run fails after the annotations were rewritten
- **THEN** the summary is still printed before the command exits non-zero

### Requirement: Runs without standard input
The validation command SHALL run to completion in update mode without reading from standard input, so that it never blocks waiting for input and works without a TTY. `NONINTERACTIVE=1` SHALL still be accepted but SHALL have no effect on update mode, because upstream `updateconfigs` does not prompt.

#### Scenario: No TTY and no stdin
- **WHEN** the command is run with standard input closed and no TTY
- **THEN** it completes with the same output and exit status as when run from a terminal

#### Scenario: Legacy flag accepted
- **WHEN** the command is run with `NONINTERACTIVE=1`
- **THEN** it behaves identically to a run without the variable

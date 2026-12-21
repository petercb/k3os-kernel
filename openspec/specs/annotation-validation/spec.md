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

### Requirement: Non-interactive mode
When `NONINTERACTIVE=1` is set, the validation command SHALL answer every interactive `updateconfigs` prompt with the default value so the run never blocks for input.

#### Scenario: Unrecognised option prompt
- **WHEN** `updateconfigs` prompts for an unrecognised config option and `NONINTERACTIVE=1` is set
- **THEN** the default answer is supplied and the run continues without user input

### Requirement: Exit status reflects outcome
The validation command SHALL exit 0 when `updateconfigs` succeeds and SHALL exit non-zero when it fails, without suppressing the make output, so the failure reason is visible to the caller.
Check-config differences that are only compiler-dependent symbols SHALL NOT count as failure.

#### Scenario: Clean annotations
- **WHEN** `updateconfigs` completes successfully
- **THEN** the command exits 0 (and not a pipeline status caused by the input feeder)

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

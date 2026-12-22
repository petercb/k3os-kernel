# Spec Delta

## ADDED Requirements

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

## MODIFIED Requirements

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

## REMOVED Requirements

### Requirement: Non-interactive mode
**Reason**: Upstream `updateconfigs` maps to the kernel `syncconfig` target, which never prompts, so answering prompts with defaults had no effect. Verified by running the validator with stdin closed and without the flag: output and exit status were identical.
**Migration**: Use "Runs without standard input". `NONINTERACTIVE=1` is still accepted and ignored, so existing commands keep working.

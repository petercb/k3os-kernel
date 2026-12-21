# kernel-version-management Specification

## Purpose

Keeps the kernel version and related Ubuntu build parameters defined in exactly one place and makes upgrading them a single validated operation.

## Requirements

### Requirement: Single source of truth
`.circleci/config.yml` pipeline parameters SHALL be the only definition of `kernel_version`, `ubuntu_build`, `ubuntu_flavour`, `ubuntu_name` and `abi_version`; the devcontainer build SHALL read them from there, and no other file SHALL hardcode a kernel version.

#### Scenario: Devcontainer reads parameters
- **WHEN** the devcontainer build arguments are computed
- **THEN** their values are read from `.circleci/config.yml`

#### Scenario: Build scripts derive values
- **WHEN** a build script needs a kernel parameter
- **THEN** it obtains it from `envvars` or `.circleci/config.yml`, not from a hardcoded literal

### Requirement: Dockerfile requires kernel build arguments
The `Dockerfile` SHALL NOT define default values for `KERNEL_VERSION`, `UBUNTU_BUILD`, `UBUNTU_FLAVOUR`, `UBUNTU_NAME` or `ABI_VERSION`, and SHALL fail the build with a message naming the missing argument when any is not supplied.

#### Scenario: All arguments supplied
- **WHEN** the image is built with all five build arguments
- **THEN** the build proceeds using those values

#### Scenario: Argument missing
- **WHEN** the image is built without `KERNEL_VERSION` (or any of the other four)
- **THEN** the build fails early with an error naming the missing argument

### Requirement: Upgrade helper
The system SHALL provide a script accepting a kernel version, Ubuntu build, Ubuntu name and ABI version that updates all corresponding values in `.circleci/config.yml` in a single operation, leaving `ubuntu_flavour` unchanged.

#### Scenario: Successful upgrade
- **WHEN** the script is run with valid new version values
- **THEN** all four parameters in `.circleci/config.yml` are updated and a summary of old and new values is printed

#### Scenario: Idempotent
- **WHEN** the script is run with the values already in `.circleci/config.yml`
- **THEN** the file is unchanged

### Requirement: Version validation before write
The upgrade script SHALL verify that the requested kernel version exists in the Ubuntu kernel source before writing any change.

#### Scenario: Nonexistent version
- **WHEN** the tag `Ubuntu-<kernel_version>-<ubuntu_build>.<abi_version>` does not exist for the given Ubuntu name
- **THEN** the script exits non-zero and `.circleci/config.yml` is not modified

#### Scenario: Wrong argument count
- **WHEN** the script is run with fewer or more than four arguments
- **THEN** it prints usage and exits non-zero without modifying any file
